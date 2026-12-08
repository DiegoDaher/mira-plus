import { DateTime } from 'luxon'
import Event, { type EventType } from '#models/event'

export interface EventFilters {
  type?: EventType
  cinema?: string
  from?: Date
  to?: Date
  includePast?: boolean
}

export default class EventQuery {
  /**
   * Events in chronological order. By default only those that have not
   * finished yet (ends_at, or starts_at when there is no end).
   */
  static filtered(filters: EventFilters) {
    const query = Event.query().preload('cinema').withCount('movies')

    if (filters.type) {
      query.where('type', filters.type)
    }
    if (filters.cinema) {
      const slug = filters.cinema
      query.whereHas('cinema', (c) => {
        c.where('slug', slug)
      })
    }
    if (filters.from) {
      query.where(
        'starts_at',
        '>=',
        DateTime.fromJSDate(filters.from, { zone: 'utc' }).toSQL({ includeOffset: false })!
      )
    }
    if (filters.to) {
      query.where(
        'starts_at',
        '<=',
        DateTime.fromJSDate(filters.to, { zone: 'utc' }).toSQL({ includeOffset: false })!
      )
    }
    if (!filters.includePast) {
      query.whereRaw('COALESCE(ends_at, starts_at) >= ?', [
        DateTime.utc().toSQL({ includeOffset: false })!,
      ])
    }

    return query.orderBy('starts_at', 'asc').orderBy('id', 'asc')
  }

  static byId(id: number) {
    return Event.query()
      .where('id', id)
      .preload('cinema')
      .preload('movies', (m) => {
        m.preload('genres', (g) => g.orderBy('name')).orderBy('event_movies.position', 'asc')
      })
  }
}
