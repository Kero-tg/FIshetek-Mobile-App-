import { asyncHandler } from '../../utils/asyncHandler.js';
import { devicesService } from './devices.service.js';

export function createDevicesController(service = devicesService) {
  return {
    list: asyncHandler(async (req, res) => {
      const result = await service.listDevices(req.user.id);
      res.status(200).json(result);
    }),

    create: asyncHandler(async (req, res) => {
      const result = await service.registerDevice(req.user.id, req.validated.body);
      res.status(201).json(result);
    }),

    sync: asyncHandler(async (req, res) => {
      const result = await service.syncDevice(
        req.user,
        req.validated.params.id,
        req.validated.body.readings
      );
      res.status(200).json(result);
    }),
  };
}

export const devicesController = createDevicesController();
