import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import Event from '#models/event'
import Movie from '#models/movie'
import Notification from '#models/notification'
import User from '#models/user'
import NotificationService from '#services/notification_service'

/**
 * Requirement 16: announces the seeded upcoming movies and events to every user (by their
 * preferences) and leaves the oldest two of user@ as read, so /avisos has both states.
 * Safe to run again: unique(user_id, type, ref_id) skips what was already sent.
 */
export default class extends BaseSeeder {
  async run() {
    const service = new NotificationService()
    const today = DateTime.now().startOf('day').toSQL({ includeOffset: false })!

    const releases = await Movie.query().where('is_upcoming', true).orderBy('release_date')
    for (const movie of releases) await service.releaseAnnounced(movie)

    const events = await Event.query().where('starts_at', '>=', today).orderBy('starts_at')
    for (const event of events) await service.eventPublished(event.id)

    const user = await User.findByOrFail('email', 'user@miraplus.test')
    const alreadyRead = await Notification.query()
      .where('user_id', user.id)
      .whereNotNull('read_at')
      .first()
    if (alreadyRead) return
    const oldest = await Notification.query()
      .where('user_id', user.id)
      .whereNull('read_at')
      .orderBy('id')
      .limit(2)
    for (const notification of oldest) {
      await notification.merge({ readAt: DateTime.now().set({ millisecond: 0 }) }).save()
    }
  }
}
