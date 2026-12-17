FROM ghcr.io/psauxwwf/tuxee:latest

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG INSTALL_LMSTUDIO_RUNTIME_PACKAGES=false
ARG INSTALL_OPTIONAL_HELPER_PACKAGES=true

RUN \
  echo "**** install packages ****" && \
  required_packages=( \
    libasound2t64 \
    libgbm1 \
    libgl1 \
    libgtk-3-0t64 \
    libnss3 \
    libsecret-1-0 \
    libvulkan1 \
    mesa-vulkan-drivers \
    rsync \
  ) && \
  lmstudio_runtime_packages=( \
    nvidia-cuda-toolkit \
    libvulkan-dev \
  ) && \
  optional_helper_packages=( \
    python3 \
    xclip \
  ) && \
  packages=("${required_packages[@]}") && \
  if [[ "${INSTALL_LMSTUDIO_RUNTIME_PACKAGES,,}" == "true" ]]; then \
    packages+=("${lmstudio_runtime_packages[@]}"); \
  fi && \
  if [[ "${INSTALL_OPTIONAL_HELPER_PACKAGES,,}" == "true" ]]; then \
    packages+=("${optional_helper_packages[@]}"); \
  fi && \
  apt-get update && \
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    "${packages[@]}" && \
  rm -rf \
    /var/lib/apt/lists/* \
    /var/cache/apt/archives/*

RUN \
  echo "**** install lm studio appimage ****" && \
  mkdir -p /opt/lm-studio /tmp/lm-studio && \
  curl -o \
    /tmp/lm-studio/lm.app -L \
    "https://lmstudio.ai/download/latest/linux/x64?format=AppImage" && \
  chmod +x /tmp/lm-studio/lm.app && \
  /tmp/lm-studio/lm.app --appimage-extract && \
  mv squashfs-root/* /opt/lm-studio/ && \
  rm -rf \
    /tmp/* \
    squashfs-root

RUN \
  echo "**** install lm studio cli ****" && \
  curl -fsSL https://lmstudio.ai/install.sh | HOME=/opt/lm-studio bash && \
  rm -rf \
    /opt/lm-studio/.cache

RUN \
  echo "**** configure lm studio ****" && \
  chmod -R o+rX /opt/lm-studio && \
  icons=(/opt/lm-studio/usr/share/icons/hicolor/*/apps/lm-studio.png) && \
  install -Dm644 \
    "${icons[0]}" \
    /usr/share/icons/hicolor/512x512/apps/lm-studio.png && \
  sed -i \
    's#^Exec=.*#Exec=/usr/bin/lm-studio#g' \
    /opt/lm-studio/*.desktop && \
  cp \
    /opt/lm-studio/*.desktop \
    /usr/share/applications/lm-studio.desktop

RUN \
  mkdir -p /opt/tuxee/lm-studio-init && \
  cp /init/openssh-server.sh /opt/tuxee/lm-studio-init/openssh-server.sh

COPY --chmod=0755 root/usr/bin/lms root/usr/bin/lm-studio /usr/bin/
COPY --chmod=0755 root/tuxee-init/ /opt/tuxee/lm-studio-init/

RUN apt-get update && \
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends libegl1 libgomp1 && \
  rm -rf /var/lib/apt/lists/*

EXPOSE 1234

# /init is a volume in the base image; keep our init scripts in an image-owned directory.
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint", "/opt/tuxee/lm-studio-init"]
CMD ["/usr/local/bin/tuxee", "serve", "--config", "/etc/tuxee/config.json"]

# set version label
ARG BUILD_DATE
ARG VERSION
LABEL build_version="${VERSION}" build_date="${BUILD_DATE}"
