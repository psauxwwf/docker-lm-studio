FROM ghcr.io/linuxserver/baseimage-selkies:debiantrixie

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG INSTALL_LMSTUDIO_RUNTIME_PACKAGES=false
ARG INSTALL_OPTIONAL_HELPER_PACKAGES=true

# title
ENV TITLE="LM Studio" \
    PIXELFLUX_WAYLAND=true \
    NO_GAMEPAD=true

RUN \
  echo "**** add icon ****" && \
  curl -o \
    /usr/share/selkies/www/icon.png \
    https://raw.githubusercontent.com/linuxserver/docker-templates/master/linuxserver.io/img/lmstudio-logo.png

RUN \
  echo "**** install packages ****" && \
  required_packages=( \
    libgtk-3-0t64 \
    kde-cli-tools \
    plasma-desktop \
    rsync \
  ) && \
  lmstudio_runtime_packages=( \
    nvidia-cuda-toolkit \
    libvulkan-dev \
  ) && \
  optional_helper_packages=( \
    python3 \
    wl-clipboard \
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
    /config/.cache \
    /config/.config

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
  echo "**** application tweaks ****" && \
  setcap -r \
    /usr/bin/kwin_wayland

# add local files
COPY /root /

# ports and volumes
EXPOSE 3000 1234

VOLUME /config

# set version label
ARG BUILD_DATE
ARG VERSION
LABEL build_version="Linuxserver.io version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="thelamer"
