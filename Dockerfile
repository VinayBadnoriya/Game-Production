# Godot 4.2.2 with GUT pre-installed for CI
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV GODOT_VERSION=4.2.2
ENV GODOT_CHANNEL=stable

# Install dependencies
RUN apt-get update && apt-get install -y \
    wget \
    unzip \
    ca-certificates \
    git \
    xvfb \
    libgl1-mesa-glx \
    libglib2.0-0 \
    libfontconfig1 \
    libxrender1 \
    libx11-6 \
    libxcursor1 \
    libxi6 \
    libxrandr2 \
    libxss1 \
    libxtst6 \
    libasound2 \
    libpulse0 \
    libdbus-1-3 \
    libudev1 \
    python3 \
    python3-pip \
    && rm -rf /var/lib/apt/lists/*

# Install Godot
RUN wget -q "https://github.com/godotengine/godot/releases/download/4.2.2-stable/Godot_v4.2.2-stable_linux.x86_64.zip" -O /tmp/godot.zip \
    && unzip -q /tmp/godot.zip -d /opt/godot \
    && chmod +x /opt/godot/Godot_v4.2.2-stable_linux.x86_64 \
    && ln -sf /opt/godot/Godot_v4.2.2-stable_linux.x86_64 /usr/local/bin/godot \
    && rm /tmp/godot.zip

# Install export templates
RUN wget -q "https://github.com/godotengine/godot/releases/download/4.2.2-stable/Godot_v4.2.2-stable_export_templates.tpz" -O /tmp/templates.tpz \
    && mkdir -p /root/.local/share/godot/export_templates/4.2.2.stable \
    && unzip -q /tmp/templates.tpz -d /root/.local/share/godot/export_templates/4.2.2.stable \
    && rm /tmp/templates.tpz

# Install GUT in the project's addons directory (where Godot expects it)
RUN mkdir -p /opt/gut \
    && git clone --depth 1 https://github.com/bitwes/Gut.git /opt/gut \
    && rm -rf /opt/gut/.git

# Install gdformat for code formatting
RUN pip3 install gdformat

# Set up virtual display for headless rendering
ENV DISPLAY=:99

# Default command
CMD ["godot", "--version"]
