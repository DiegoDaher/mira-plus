import MovieQuery, { type MovieFilters } from '#queries/movie_query'

export default class MovieService {
  async list(filters: MovieFilters & { page?: number; perPage?: number }) {
    const { page = 1, perPage = 20, ...rest } = filters
    return MovieQuery.filtered(rest).paginate(page, perPage)
  }

  async findOrFail(id: number) {
    return MovieQuery.byId(id).firstOrFail()
  }
}
