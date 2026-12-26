# Render man/figures/schema.mmd to PNG. Requires webshot2 and Chrome.
SOURCE <- "man/figures/schema.mmd"
OUTPUT <- "man/figures/schema.png"
# Pinned: same source, same image
MERMAID_URL <- "https://cdn.jsdelivr.net/npm/mermaid@11.16.1/dist/mermaid.min.js"
RENDER_DELAY_S <- 3
PNG_ZOOM <- 2
# Wider than the schema, else it is cropped
VIEWPORT_WIDTH_PX <- 2000

# Download first: a network failure stops the build
mermaid_js <- tempfile(fileext = ".js")
download.file(MERMAID_URL, mermaid_js, mode = "wb", quiet = TRUE)

# Escape HTML so that Mermaid reads the source unchanged
schema <- paste(readLines(SOURCE, encoding = "UTF-8"), collapse = "\n")
schema <- gsub("&", "&amp;", schema, fixed = TRUE)
schema <- gsub("<", "&lt;", schema, fixed = TRUE)

page <- sprintf(
  '<!DOCTYPE html>
<meta charset="utf-8">
<div id="schema" style="display:inline-block;padding:8px;background:white">
<pre class="mermaid" style="margin:0">%s</pre>
</div>
<script src="%s"></script>
<script>
mermaid.initialize({ startOnLoad: true, flowchart: { useMaxWidth: false } });
</script>',
  schema,
  basename(mermaid_js)
)

html <- tempfile(fileext = ".html")
writeLines(enc2utf8(page), html, useBytes = TRUE)

webshot2::webshot(
  html,
  OUTPUT,
  selector = "#schema",
  vwidth = VIEWPORT_WIDTH_PX,
  delay = RENDER_DELAY_S,
  zoom = PNG_ZOOM
)
