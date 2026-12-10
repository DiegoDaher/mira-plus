import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import RoomService from '#services/room_service'
import {
  createRoomValidator,
  roomIdValidator,
  roomLayoutValidator,
  updateRoomValidator,
} from '#validators/room'

/**
 * Requirement 17: rooms (salas) and their seat layout. Every route is admin only.
 */
@inject()
export default class RoomsController {
  constructor(private roomService: RoomService) {}

  async show({ request }: HttpContext) {
    const { params } = await request.validateUsing(roomIdValidator)
    return { data: await this.roomService.find(params.id) }
  }

  /** POST /cinemas/:id/rooms */
  async store({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(roomIdValidator)
    const data = await request.validateUsing(createRoomValidator)
    return response.created({ data: await this.roomService.create(params.id, data) })
  }

  async update({ request }: HttpContext) {
    const { params } = await request.validateUsing(roomIdValidator)
    const data = await request.validateUsing(updateRoomValidator)
    return { data: await this.roomService.update(params.id, data) }
  }

  /** PUT /rooms/:id/seats */
  async replaceSeats({ request }: HttpContext) {
    const { params } = await request.validateUsing(roomIdValidator)
    const layout = await request.validateUsing(roomLayoutValidator)
    return { data: await this.roomService.replaceSeats(params.id, layout) }
  }

  async destroy({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(roomIdValidator)
    await this.roomService.delete(params.id)
    return response.noContent()
  }
}
