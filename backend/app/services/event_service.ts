import { DateTime } from 'luxon'
import string from '@adonisjs/core/helpers/string'
import db from '@adonisjs/lucid/services/db'
import { errors as vineErrors } from '@vinejs/vine'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import Event, { type EventType } from '#models/event'
import EventQuery, { type EventFilters } from '#queries/event_query'
import NotificationService from '#services/notification_service'

export type EventInput = {
  cinemaId: number
  title: string
  type: EventType
  description: string
  posterUrl?: string | null
  startsAt: Date
  endsAt?: Date | null
  price?: number | null
  capacity?: number | null
  movieIds?: number[]
}

export default class EventService {
  async list(filters: EventFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 20, ...rest } = filters
    return EventQuery.filtered(rest).paginate(page, perPage)
  }

  async findOrFail(id: number) {
    return EventQuery.byId(id).firstOrFail()
  }

  async create(input: EventInput) {
    const { movieIds = [], ...fields } = input
    const id = await db.transaction(async (trx) => {
      const event = new Event().useTransaction(trx)
      event.merge(this.toColumns(fields))
      event.slug = await this.uniqueSlug(fields.title, trx)
      this.assertDates(event)
      await event.save()
      await this.syncMovies(event, movieIds, trx)
      return event.id
    })
    // Requirement 16: notice for everyone with `notifyEvents` on.
    await new NotificationService().eventPublished(id)
    return this.findOrFail(id)
  }

  async update(id: number, input: Partial<EventInput>) {
    const { movieIds, ...fields } = input
    await db.transaction(async (trx) => {
      const event = await Event.findOrFail(id, { client: trx })
      event.merge(this.toColumns(fields))
      this.assertDates(event)
      await event.save()
      if (movieIds) await this.syncMovies(event, movieIds, trx)
    })
    return this.findOrFail(id)
  }

  async delete(id: number) {
    const event = await Event.findOrFail(id)
    await event.delete()
  }

  private toColumns(fields: Partial<Omit<EventInput, 'movieIds'>>) {
    const { startsAt, endsAt, ...rest } = fields
    return {
      ...rest,
      ...(startsAt !== undefined && { startsAt: DateTime.fromJSDate(startsAt, { zone: 'utc' }) }),
      ...(endsAt !== undefined && {
        endsAt: endsAt ? DateTime.fromJSDate(endsAt, { zone: 'utc' }) : null,
      }),
    }
  }

  /** ends_at must come after starts_at (vine's afterField cannot compare ISO dates). */
  private assertDates(event: Event) {
    if (event.endsAt && event.endsAt <= event.startsAt) {
      throw new vineErrors.E_VALIDATION_ERROR([
        {
          field: 'endsAt',
          rule: 'date.after',
          message: 'La fecha de fin debe ser posterior a la de inicio',
        },
      ])
    }
  }

  /** movieIds order becomes the screening order (position). */
  private async syncMovies(event: Event, movieIds: number[], trx: TransactionClientContract) {
    const rows = Object.fromEntries(movieIds.map((id, index) => [id, { position: index + 1 }]))
    await event.related('movies').sync(rows, true, trx)
  }

  private async uniqueSlug(title: string, trx: TransactionClientContract) {
    const base = string.slug(title, { lower: true, strict: true }).slice(0, 150) || 'evento'
    let slug = base
    for (let n = 2; await Event.query({ client: trx }).where('slug', slug).first(); n++) {
      slug = `${base}-${n}`
    }
    return slug
  }
}
