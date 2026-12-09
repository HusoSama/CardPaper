const videoExtensions = ["mp4", "webm", "mkv", "mov"];

function videoFormat(path) {
  const extension = path.slice(path.lastIndexOf(".") + 1).toLowerCase();
  if (!videoExtensions.includes(extension)) return "";
  return extension === "mkv" || extension === "webm" ? "matroska" : "mov";
}

function isVideo(path) {
  return videoFormat(path) !== "";
}

function fileUrl(path) {
  return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
}
