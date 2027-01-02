// Proves that a worker of the page's own starts, and that it cannot reach the internet either.
self.onmessage = async e => {
  const outside = await fetch("https://example.com/").then(() => "reached", () => "blocked");
  self.postMessage({ echo: e.data, outside });
};
