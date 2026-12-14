import { Exception } from '@adonisjs/core/exceptions'
import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import Event, { type EventType } from '#models/event'
import type Movie from '#models/movie'
import Notification, { type NotificationType } from '#models/notification'
import { CINEMA_ZONE } from '#models/showtime'
import type User from '#models/user'

export interface NotificationFilters {
  unread?: boolean
  page?: number
  perPage?: number
}

const EVENT_LABELS: Record<EventType, string> = {
  festival: 'Festival',
  premiere: 'Premiere',
  marathon: 'Maratón',
  special_screening: 'Función especial',
}

/** «sábado 13 de diciembre» in the cinemas' zone. */
const localDay = (date: DateTime) =>
  date.setZone(CINEMA_ZONE).setLocale('es').toFormat("cccc d 'de' LLLL")
const localTime = (date: DateTime) => date.setZone(CINEMA_ZONE).toFormat('HH:mm')
const sql = (date: DateTime) => date.toUTC().toSQL({ includeOffset: false })!

/** Hours ahead a reservation reminder appears. */
export const REMINDER_HOURS = 24

/**
 * Requirement 16: avisos.
 *
 * Releases and events are sent to every user whose profile allows them
 * (`notifyReleases` / `notifyEvents`; without a preferences row the default is yes) with
 * one INSERT IGNORE … SELECT: unique(user_id, type, ref_id) makes repeating it harmless.
 * Reservation reminders are created when the user reads their notices (no scheduler
 * needed): one per confirmed reservation that starts within REMINDER_HOURS.
 * Reading also hides releases or events the user turned off after they were sent.
 */
export default class NotificationService {
  /** A new upcoming movie. Returns how many users got it. */
  async releaseAnnounced(movie: Movie) {
    const when = movie.releaseDate ? ` Llega el ${localDay(movie.releaseDate)}.` : ''
    return this.fanOut('release', 'notify_releases', {
      title: `Próximo estreno: ${movie.title}`,
      body: `Mira el tráiler y la cuenta regresiva.${when}`,
      link: `/estrenos/${movie.id}`,
      refId: movie.id,
    })
  }

  /** A new event. Returns how many users got it. */
  async eventPublished(eventId: number) {
    const event = await Event.query().where('id', eventId).preload('cinema').firstOrFail()
    return this.fanOut('event', 'notify_events', {
      title: `${EVENT_LABELS[event.type]}: ${event.title}`,
      body: `${event.cinema.name} · ${localDay(event.startsAt)} a las ${localTime(event.startsAt)}.`,
      link: `/eventos/${event.id}`,
      refId: event.id,
    })
  }

  /** Reminders of the user's showtimes in the next REMINDER_HOURS (idempotent). */
  async remindReservations(user: User) {
    const now = DateTime.now()
    const rows: {
      id: number
      starts_at: Date
      title: string
      cinema: string
      seat_labels: string
    }[] = await db
      .from('reservations as r')
      .join('showtimes as s', 's.id', 'r.showtime_id')
      .join('movies as m', 'm.id', 's.movie_id')
      .join('rooms as ro', 'ro.id', 's.room_id')
      .join('cinemas as c', 'c.id', 'ro.cinema_id')
      .where('r.user_id', user.id)
      .where('r.status', 'confirmed')
      .where('s.starts_at', '>=', sql(now))
      .where('s.starts_at', '<', sql(now.plus({ hours: REMINDER_HOURS })))
      .select('r.id', 's.starts_at', 'm.title', 'c.name as cinema', 'r.seat_labels')
    if (rows.length === 0) return 0

    const today = now.setZone(CINEMA_ZONE).toISODate()
    for (const row of rows) {
      const startsAt = DateTime.fromJSDate(row.starts_at, { zone: 'utc' })
      const day = startsAt.setZone(CINEMA_ZONE).toISODate() === today ? 'hoy' : 'mañana'
      await db.rawQuery(
        `INSERT IGNORE INTO notifications (user_id, type, title, body, link, ref_id, created_at)
         VALUES (?, 'reservation', ?, ?, ?, ?, ?)`,
        [
          user.id,
          `Tu función de ${row.title} es ${day} a las ${localTime(startsAt)}`,
          `${row.cinema} · asientos ${row.seat_labels}. Ten listo tu boleto QR.`,
          `/reservas/${row.id}`,
          row.id,
          sql(now),
        ]
      )
    }
    return rows.length
  }

  /** GET /notifications: newest first; `unread` keeps only the unread ones. */
  async list(user: User, filters: NotificationFilters) {
    await this.remindReservations(user)
    const { page = 1, perPage = 20, unread } = filters
    const query = this.visibleTo(user)
    if (unread) query.whereNull('read_at')
    return query.orderBy('created_at', 'desc').orderBy('id', 'desc').paginate(page, perPage)
  }

  async unreadCount(user: User) {
    await this.remindReservations(user)
    const [row] = await this.visibleTo(user).whereNull('read_at').count('* as total')
    return Number(row.$extras.total)
  }

  /** Only its owner (403); 404 if it does not exist. Reading twice keeps the first date. */
  async markRead(user: User, id: number) {
    const notification = await this.owned(user, id)
    if (!notification.readAt) {
      await notification.merge({ readAt: DateTime.now().set({ millisecond: 0 }) }).save()
    }
    return notification
  }

  /** Returns how many changed. */
  async markAllRead(user: User) {
    const updated = await Notification.query()
      .where('user_id', user.id)
      .whereNull('read_at')
      .update({ read_at: sql(DateTime.now()) })
    return Number(Array.isArray(updated) ? updated[0] : updated)
  }

  async delete(user: User, id: number) {
    const notification = await this.owned(user, id)
    await notification.delete()
  }

  /** The user's notices, minus the types their profile turned off. */
  private visibleTo(user: User) {
    return Notification.query()
      .where('user_id', user.id)
      .whereNot((q) => {
        q.where('type', 'release').whereExists((p) =>
          p
            .from('user_preferences')
            .where('user_preferences.user_id', user.id)
            .where('notify_releases', false)
        )
      })
      .whereNot((q) => {
        q.where('type', 'event').whereExists((p) =>
          p
            .from('user_preferences')
            .where('user_preferences.user_id', user.id)
            .where('notify_events', false)
        )
      })
  }

  private async owned(user: User, id: number) {
    const notification = await Notification.findOrFail(id)
    if (notification.userId !== user.id) {
      throw new Exception('Este aviso no es tuyo', { status: 403 })
    }
    return notification
  }

  /**
   * One row per user whose preference column allows it, in a single statement:
   * INSERT IGNORE INTO notifications (...) SELECT u.id, ... FROM users u
   * LEFT JOIN user_preferences p ON p.user_id = u.id WHERE COALESCE(p.<column>, 1) = 1
   */
  private async fanOut(
    type: NotificationType,
    preference: 'notify_releases' | 'notify_events',
    notice: { title: string; body: string; link: string; refId: number }
  ) {
    const [result] = await db.rawQuery(
      `INSERT IGNORE INTO notifications (user_id, type, title, body, link, ref_id, created_at)
       SELECT u.id, ?, ?, ?, ?, ?, ?
       FROM users u
       LEFT JOIN user_preferences p ON p.user_id = u.id
       WHERE COALESCE(p.${preference}, 1) = 1`,
      [type, notice.title, notice.body, notice.link, notice.refId, sql(DateTime.now())]
    )
    return Number(result?.affectedRows ?? 0)
  }
}
