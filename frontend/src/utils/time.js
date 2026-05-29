export function formatElapsedMin(occupiedTime) {
  if (!occupiedTime) return null;
  const start = new Date(occupiedTime).getTime();
  const now = Date.now();
  const minutes = Math.floor((now - start) / 60000);
  return `${minutes} Min`;
}

export function formatWaiting(waitingStartTime) {
  if (!waitingStartTime) return null;
  const start = new Date(waitingStartTime).getTime();
  const now = Date.now();
  const totalSec = Math.floor((now - start) / 1000);
  if (totalSec < 60) return `${totalSec}s`;
  const min = Math.floor(totalSec / 60);
  const sec = totalSec % 60;
  return `${min} Min ${sec}s`;
}

export function formatClockTime(isoString) {
  if (!isoString) return null;
  const d = new Date(isoString);
  let hour = d.getHours() % 12 || 12;
  const minute = d.getMinutes().toString().padStart(2, "0");
  const ampm = d.getHours() < 12 ? "AM" : "PM";
  return `${hour}:${minute} ${ampm}`;
}
