import ShowtimeQuery, { type ShowtimeFilters } from '#queries/showtime_query'

export default class ShowtimeService {
  async list(filters: ShowtimeFilters) {
    return ShowtimeQuery.filtered(filters)
  }

  /** 404 (E_ROW_NOT_FOUND) when the showtime does not exist. */
  async find(id: number) {
    return ShowtimeQuery.byId(id).firstOrFail()
  }
}
