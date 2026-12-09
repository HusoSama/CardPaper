function parseValue(value) {
  if (value === "true") return true;
  if (value === "false") return false;

  if (value !== "" && !isNaN(Number(value))) {
    return Number(value);
  }

  return value;
}

function parse(content) {
  const config = Object.create(null);
  const lines = content.split("\n");

  let section = null;

  for (const rawLine of lines) {
    const line = rawLine.trim();

    // Boş satırları ve yorumları atla
    if (!line || line.startsWith("#")) {
      continue;
    }

    // Yeni ayar kategorisi
    if (line.endsWith("{")) {
      section = line.slice(0, -1).trim();
      if (!config[section]) config[section] = Object.create(null);
      continue;
    }

    // Kategoriyi kapat
    if (line === "}") {
      section = null;
      continue;
    }

    // Key-value ayrımı
    const separator = line.indexOf("=");

    if (separator === -1 || section === null) {
      continue;
    }

    const key = line.slice(0, separator).trim();
    const value = line.slice(separator + 1).trim();

    config[section][key] = ((section === "general" && key === "wallpaper_path") || (section === "backend" && key === "namespace")) ? value : parseValue(value);
  }

  return config;
}

// Defaults used when the file is absent or a setting is invalid.
const defaults = {
  general: {
    wallpaper_path: "~/Pictures/Wallpaper",
    recursive_scan: true,
    live_preview: true,
    loop: true,
  },
  appearance: {
    overlay_height: 60,
    background_visible: true,
    background_border: true,
    container_left_margin: 0,
    container_right_margin: 0,
  },
  cards: {
    width: 240,
    height: 360,
    spacing: 60,
    border_radius: 16,
    rotation: 8,
    selected_scale: 1.2,
    visible_count: 5,
  },
  animations: { enabled: true, duration: 250 },
  controls: { scroll_delay: 250 },
  backend: { namespace: "", transition_type: "fade", transition_duration: 350 },
};

const ranges = {
  appearance: {
    overlay_height: [1, 100],
    container_left_margin: [0, 8192],
    container_right_margin: [0, 8192],
  },
  cards: {
    width: [1, 8192],
    height: [1, 8192],
    spacing: [0, 2147483647],
    border_radius: [0, 2147483647],
    rotation: [-360, 360],
    selected_scale: [0.01, 100],
    visible_count: [1, 31],
  },
  animations: { duration: [0, 10000] },
  controls: { scroll_delay: [0, 10000] },
  backend: { transition_duration: [0, 10000] },
};

const transitions = [
  "none", "simple", "fade", "left", "right", "top", "bottom", "wipe",
  "wave", "grow", "center", "any", "outer", "random",
];

function validate(config) {
  const appearance = config.appearance;
  if (appearance && appearance.background_border === undefined && typeof appearance.blur_border === "boolean") {
    appearance.background_border = appearance.blur_border;
  }

  for (const [section, settings] of Object.entries(defaults)) {
    if (!config[section]) config[section] = {};
    for (const [key, fallback] of Object.entries(settings)) {
      const value = config[section][key];
      let valid = typeof value === typeof fallback;

      if (valid && typeof fallback === "number") {
        const [minimum, maximum] = ranges[section][key];
        const acceptsFraction = key === "overlay_height" || key === "rotation" || key === "selected_scale";
        valid = value >= minimum && value <= maximum && (acceptsFraction || Number.isInteger(value));
      } else if (valid && key === "transition_type") {
        valid = transitions.includes(value);
      } else if (valid && section === "backend" && key === "namespace") {
        valid = /^[a-zA-Z0-9_.-]*$/.test(value);
      }

      if (!valid) {
        config[section][key] = fallback;
      }
    }
  }

  return config;
}
