// WP-07: the entry the cursor is on after a key.
export function move(index, key, count) {
  if (key === "j") return Math.min(index + 1, count - 1);
  if (key === "k") return Math.max(index - 1, 0);
  return index;
}
