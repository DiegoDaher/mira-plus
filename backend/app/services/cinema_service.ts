import CinemaQuery, { type CinemaFilters } from '#queries/cinema_query'

export default class CinemaService {
  async list(filters: CinemaFilters) {
    return CinemaQuery.filtered(filters)
  }

  /** 404 (E_ROW_NOT_FOUND) when the cinema does not exist. */
  async find(id: number) {
    return CinemaQuery.byId(id).firstOrFail()
  }
}
