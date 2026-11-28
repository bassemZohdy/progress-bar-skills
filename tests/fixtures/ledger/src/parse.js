// WP-02: the entries of an RSS 2.0 or Atom 1.0 document, as { title, link }.
export function parseFeed(xml) {
  const atom = /<feed[\s>]/.test(xml);
  const blocks = xml.match(atom ? /<entry[\s\S]*?<\/entry>/g : /<item[\s\S]*?<\/item>/g) || [];
  return blocks.map((b) => ({
    title: (b.match(/<title[^>]*>([\s\S]*?)<\/title>/) || [])[1] || "",
    link: atom ? (b.match(/<link[^>]*href="([^"]*)"/) || [])[1] || "" : (b.match(/<link>([\s\S]*?)<\/link>/) || [])[1] || "",
  }));
}
