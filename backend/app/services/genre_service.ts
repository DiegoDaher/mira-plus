import ConflictException from '#exceptions/conflict_exception'
import Genre from '#models/genre'
import { uniqueSlug } from '#services/helpers'

export default class GenreService {
  async list() {
    return Genre.query().withCount('movies').orderBy('name')
  }

  /** Requirement 17 (admin). A repeated name hits the unique index → 409. */
  async create(name: string) {
    await this.assertFreeName(name)
    const slug = await uniqueSlug('genres', name, { fallback: 'genero', maxLength: 60 })
    const genre = await Genre.create({ name, slug })
    return this.withCount(genre.id)
  }

  /** Renaming also renames the slug used by the catalog filters. */
  async update(id: number, name: string) {
    const genre = await Genre.findOrFail(id)
    if (genre.name !== name) {
      await this.assertFreeName(name, id)
      genre.merge({
        name,
        slug: await uniqueSlug('genres', name, { fallback: 'genero', maxLength: 60 }),
      })
      await genre.save()
    }
    return this.withCount(id)
  }

  /** 409 while a movie still uses it, so no movie loses its genre by surprise. */
  async delete(id: number) {
    const genre = await this.withCount(id)
    const movies = Number(genre.$extras.movies_count)
    if (movies > 0) {
      throw new ConflictException(
        `No se puede eliminar «${genre.name}»: ${movies} ${movies === 1 ? 'película lo usa' : 'películas lo usan'}`,
        [{ rule: 'in_use', message: `${movies}`, meta: { movies } }]
      )
    }
    await genre.delete()
  }

  /** Friendly 409 before the unique index (which still covers concurrent requests). */
  private async assertFreeName(name: string, exceptId?: number) {
    const taken = await Genre.query()
      .where('name', name)
      .if(exceptId, (q) => q.whereNot('id', exceptId!))
      .first()
    if (taken) throw new ConflictException(`Ya existe el género «${name}»`)
  }

  private withCount(id: number) {
    return Genre.query().where('id', id).withCount('movies').firstOrFail()
  }
}
