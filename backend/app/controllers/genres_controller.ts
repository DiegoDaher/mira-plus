import { inject } from '@adonisjs/core'
import GenreService from '#services/genre_service'

@inject()
export default class GenresController {
  constructor(private genreService: GenreService) {}

  async index() {
    return { data: await this.genreService.list() }
  }
}
