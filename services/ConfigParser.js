function parseValue(value) {
  if (value === "true") return true;
  if (value === "false") return false;

  if (value !== "" && !isNaN(Number(value))) {
    return Number(value);
  }

  return value;
}

function parse(content) {
  const config = {};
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
      config[section] = {};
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

    config[section][key] = parseValue(value);
  }

  return config;
}
