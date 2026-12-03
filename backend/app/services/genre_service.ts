import Genre from '#models/genre'

export default class GenreService {
  async list() {
    return Genre.query().orderBy('name')
  }
}
