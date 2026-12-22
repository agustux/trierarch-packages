# Not ARCH: kernel and Android builds often export it.
DIST_ARCH ?= aarch64
CC = aarch64-linux-gnu-gcc
DIST_DIR := dist/linux/$(DIST_ARCH)
CFLAGS ?= -O2 -fPIC -Wall -Wextra -Werror
LDFLAGS ?= -shared
LDLIBS ?= -ldl

PROBE_OUT := $(DIST_DIR)/libdrm-lease-probe.so
COMPAT_OUT := $(DIST_DIR)/libdrm-lease-compat.so
PRIME_OUT := $(DIST_DIR)/libdrm-prime-compat.so
NAME_OUT := $(DIST_DIR)/libdrm-device-name-compat.so
SINGLE_OUT := $(DIST_DIR)/libgbm-single-device.so
COMBINED_OUT := $(DIST_DIR)/libaquamarine-compat.so

.PHONY: all probe compat prime name single combined clean

all: probe compat prime name single combined

probe: $(PROBE_OUT)

compat: $(COMPAT_OUT)

prime: $(PRIME_OUT)

name: $(NAME_OUT)

single: $(SINGLE_OUT)

combined: $(COMBINED_OUT)

$(PROBE_OUT): src/drm_lease_probe.c
	mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS)

$(COMPAT_OUT): src/drm_lease_compat.c
	mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS)

$(PRIME_OUT): src/drm_prime_compat.c
	mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS)

$(NAME_OUT): src/drm_device_name_compat.c
	mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS)

$(SINGLE_OUT): src/gbm_single_device.c
	mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS) -pthread

$(COMBINED_OUT): src/aquamarine_compat.c
	mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS) -pthread

clean:
	rm -f $(PROBE_OUT) $(COMPAT_OUT) $(PRIME_OUT) $(NAME_OUT) $(SINGLE_OUT) $(COMBINED_OUT)
