#ifndef TRIERARCH_WAYLAND_DMABUF_FEEDBACK_DEVICE_H
#define TRIERARCH_WAYLAND_DMABUF_FEEDBACK_DEVICE_H

#include <stdbool.h>
#include <stdint.h>

struct wayland_server;
struct trierarch_dmabuf_feedback_device;

struct trierarch_dmabuf_feedback_device *trierarch_dmabuf_feedback_device_create(
        struct wayland_server *server, const char *runtime_dir);
void trierarch_dmabuf_feedback_device_destroy(struct trierarch_dmabuf_feedback_device *device);
/* Guest (glibc) dev_t encoding; 32-bit bionic dev_t is only 4 bytes. */
bool trierarch_dmabuf_feedback_device_get(const struct trierarch_dmabuf_feedback_device *device,
        uint64_t *result);

#endif
