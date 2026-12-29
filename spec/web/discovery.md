# Discovery

The [Web Profile 0.1 draft](profile.md) uses the
[llms.txt proposal](https://llmstxt.org/). Each English HTML page advertises
the [index](../../public/llms.txt) with `rel="describedby"` and its Markdown
version with `rel="alternate" type="text/markdown"`. The index links the four
renderings and unsigned manifest alongside the pages, design and proof
references maintained in the [English guide](guide.txt).

Run `npm ci` once, then `npm run profile` after an edit. Commit the generated
files under `public/` so the Worker can serve them directly. The
[generator](generate.mjs) reads an explicit list of English HTML pages.
Titles and descriptions come from their heads. The [renderer](markdown.mjs)
converts static article content, keeping research caveats, tables, code and
links to HTML fragments. Interactive examples belong on the HTML pages.
Forms, signup data and translation catalogues are outside this profile.

The [tests](../../tests/web-profile.test.js) run in the existing Node CI job.
They check local discovery, output drift and claim bindings. External pages
can change. A summary in the index is a navigation aid and carries no
decision or authority.
