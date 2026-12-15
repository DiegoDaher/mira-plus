import Cinema from '#models/cinema'
import CinemaQuery, { type CinemaFilters } from '#queries/cinema_query'
import { assertNoActiveReservations, uniqueSlug } from '#services/helpers'

export type CinemaInput = { name: string; address: string; city: string }

export default class CinemaService {
  async list(filters: CinemaFilters) {
    return CinemaQuery.filtered(filters)
  }

  /** 404 (E_ROW_NOT_FOUND) when the cinema does not exist. */
  async find(id: number) {
    return CinemaQuery.byId(id).firstOrFail()
  }

  /** Requirement 17 (admin): the slug comes from the name and never changes afterwards. */
  async create(input: CinemaInput) {
    const slug = await uniqueSlug('cinemas', input.name, { fallback: 'cine', maxLength: 140 })
    const cinema = await Cinema.create({ ...input, slug })
    return this.find(cinema.id)
  }

  async update(id: number, input: Partial<CinemaInput>) {
    const cinema = await Cinema.findOrFail(id)
    await cinema.merge(input).save()
    return this.find(id)
  }

  /** 409 while any of its rooms has confirmed reservations for upcoming showtimes. */
  async delete(id: number) {
    const cinema = await Cinema.findOrFail(id)
    await assertNoActiveReservations({ cinemaId: id }, `«${cinema.name}»`)
    await cinema.delete()
  }
}
