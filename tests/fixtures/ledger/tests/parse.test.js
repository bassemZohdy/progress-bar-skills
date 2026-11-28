import { test } from "node:test";
import assert from "node:assert/strict";
import { parseFeed } from "../src/parse.js";
import { move } from "../src/keys.js";

test("an RSS item has its title and link", () => {
  const xml = "<rss><channel><item><title>One</title><link>https://a.example/1</link></item></channel></rss>";
  assert.deepEqual(parseFeed(xml), [{ title: "One", link: "https://a.example/1" }]);
});

test("an Atom entry has its title and link", () => {
  const xml = '<feed><entry><title>Two</title><link href="https://a.example/2"/></entry></feed>';
  assert.deepEqual(parseFeed(xml), [{ title: "Two", link: "https://a.example/2" }]);
});

test("j and k move the cursor inside the list", () => {
  assert.equal(move(0, "j", 3), 1);
  assert.equal(move(0, "k", 3), 0);
});
