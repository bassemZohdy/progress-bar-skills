// WP-01: fetch a feed by its address and return its text.
export async function fetchFeed(url, get = fetch) {
  const res = await get(url);
  if (!res.ok) throw new Error(`cannot fetch ${url}: ${res.status}`);
  return res.text();
}
