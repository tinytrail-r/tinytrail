# Functions recorded automatically

Files saved with the functions on this page are recorded automatically
once you have called
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
at the top of the script.

## Base R and graphics

- **Base R:** [`write.csv()`](https://rdrr.io/r/utils/write.table.html),
  [`write.csv2()`](https://rdrr.io/r/utils/write.table.html),
  [`write.table()`](https://rdrr.io/r/utils/write.table.html),
  [`saveRDS()`](https://rdrr.io/r/base/readRDS.html),
  [`save()`](https://rdrr.io/r/base/save.html),
  [`write()`](https://rdrr.io/r/base/write.html),
  [`writeLines()`](https://rdrr.io/r/base/writeLines.html),
  [`dput()`](https://rdrr.io/r/base/dput.html),
  [`dump()`](https://rdrr.io/r/base/dump.html),
  [`sink()`](https://rdrr.io/r/base/sink.html)

- **Graphics devices:** [`png()`](https://rdrr.io/r/grDevices/png.html),
  [`jpeg()`](https://rdrr.io/r/grDevices/png.html),
  [`tiff()`](https://rdrr.io/r/grDevices/png.html),
  [`bmp()`](https://rdrr.io/r/grDevices/png.html),
  [`pdf()`](https://rdrr.io/r/grDevices/pdf.html),
  [`cairo_pdf()`](https://rdrr.io/r/grDevices/cairo.html),
  [`cairo_ps()`](https://rdrr.io/r/grDevices/cairo.html),
  [`svg()`](https://rdrr.io/r/grDevices/cairo.html),
  [`postscript()`](https://rdrr.io/r/grDevices/postscript.html),
  [`bitmap()`](https://rdrr.io/r/grDevices/dev2bitmap.html)

- **ragg:** `agg_png()`, `agg_jpeg()`, `agg_tiff()`, `agg_webp()`,
  `agg_ppm()`

- **Cairo:** `Cairo()`, `CairoPNG()`, `CairoJPEG()`, `CairoTIFF()`,
  `CairoPDF()`, `CairoSVG()`, `CairoPS()`

- **svglite, ggiraph, devEMF, tikzDevice:** `svglite()`, `dsvg()`,
  `emf()`, `tikz()`

- **ggplot2:** `ggsave()`

- **cowplot:** `save_plot()`, `ggsave2()`

- **gganimate:** `anim_save()`

- **gifski:** `gifski()`, `save_gif()`

- **animation:** `saveGIF()`, `saveVideo()`, `saveHTML()`

- **av:** `av_encode_video()`, `av_capture_graphics()`

- **DiagrammeR:** `export_graph()`

- **rgl:** `writeOBJ()`, `writeSTL()`, `writePLY()`, `rgl.postscript()`

- **rsvg:** `rsvg_png()`, `rsvg_webp()`, `rsvg_pdf()`, `rsvg_svg()`,
  `rsvg_ps()`, `rsvg_eps()`

- **magick:** `image_write()`, `image_write_gif()`,
  `image_write_video()`

- **png, jpeg, tiff, webp:** `writePNG()`, `writeJPEG()`, `writeTIFF()`,
  `write_webp()`

- **ijtiff, pixmap:** `write_tif()`, `write.pnm()`

## Data

- **readr:** `write_csv()`, `write_csv2()`, `write_tsv()`,
  `write_delim()`, `write_excel_csv()`, `write_excel_csv2()`,
  `write_rds()`, `write_lines()`, `write_file()`

- **vroom:** `vroom_write()`, `vroom_write_lines()`

- **data.table:** `fwrite()`

- **nanoparquet:** `write_parquet()`, `append_parquet()`

- **arrow:** `write_parquet()`, `write_feather()`, `write_ipc_file()`,
  `write_ipc_stream()`, `write_csv_arrow()`, and the folders written by
  `write_dataset()`, `write_csv_dataset()`, `write_tsv_dataset()` and
  `write_delim_dataset()`

- **duckplyr:** `compute_parquet()`, `compute_csv()`

- **feather:** `write_feather()`

- **fst:** `write_fst()`, `write.fst()`

- **qs2, qs:** `qs_save()`, `qd_save()`, `qsave()`

- **haven:** `write_sav()`, `write_dta()`, `write_sas()`, `write_xpt()`

- **foreign:** `write.dta()`, `write.dbf()`, `write.foreign()` (the data
  file), `write.arff()`

- **readstata13:** `save.dta13()`

- **SASxport:** `write.xport()`

- **R.matlab, rmatio:** `writeMat()`, `write.mat()`

- **xgboost, safetensors:** `xgb.save()`, `safe_save_file()`

- **jsonlite:** `write_json()`

- **yaml:** `write_yaml()`

- **xml2:** `write_xml()`, `write_html()`

- **ini, configr:** `write.ini()`, `write.config()`

- **stringi:** `stri_write_lines()`

- **rio:** `export()`

- **ape, seqinr:** `write.tree()`, `write.nexus()`, `write.dna()`,
  `write.FASTA()`, `write.fasta()`

- **RNifti, tuneR:** `writeNifti()`, `writeWave()`

- **Archives:** [`zip()`](https://rdrr.io/r/utils/zip.html) and
  [`tar()`](https://rdrr.io/r/utils/tar.html) in utils,
  [`zip()`](https://rdrr.io/r/utils/zip.html) and `zipr()` in zip,
  `archive_write_files()` and `archive_write_dir()` in archive

## Excel and OpenDocument

- **writexl:** `write_xlsx()`

- **openxlsx:** `write.xlsx()`, `saveWorkbook()`

- **openxlsx2:** `write_xlsx()`, `wb_save()` (but not `wb$save()`)

- **xlsx:** `write.xlsx()`, `write.xlsx2()`, `saveWorkbook()`

- **XLConnect:** `saveWorkbook()`, `writeWorksheetToFile()`,
  `writeNamedRegionToFile()`

- **WriteXLS:** `WriteXLS()`

- **readODS:** `write_ods()`, `write_fods()`

## Tables, documents and web pages

- **tinytable:** `save_tt()`

- **kableExtra:** `save_kable()`

- **gt:** `gtsave()`

- **xtable:** [`print()`](https://rdrr.io/r/base/print.html) with `file`

- **stargazer:** `stargazer()` with `out`

- **texreg:** `texreg()`, `htmlreg()`, `wordreg()`, `screenreg()` and
  `plotreg()` with `file`

- **Hmisc:** `latex()` and `html()` for data frames

- **tables, tableHTML:**
  [`toLatex()`](https://rdrr.io/r/utils/toLatex.html), `toHTML()`,
  `write_tableHTML()`

- **memisc:** `write_html()`, `write.mtable()`

- **formatters:** `export_as_txt()`, `export_as_rtf()`

- **reporter:** `write_report()`

- **arsenal:** `write2word()`, `write2html()`, `write2pdf()`

- **compareGroups:** `export2word()`, `export2pdf()`

- **flextable:** `save_as_docx()`, `save_as_html()`, `save_as_pptx()`,
  `save_as_image()`, `save_as_rtf()`

- **officer:** [`print()`](https://rdrr.io/r/base/print.html) with
  `target`

- **huxtable:** `quick_docx()`, `quick_xlsx()`, `quick_html()`,
  `quick_pdf()`, `quick_pptx()`, `quick_latex()`, `quick_rtf()`

- **htmlwidgets, htmltools:** `saveWidget()`, `save_html()`

- **visNetwork, networkD3:** `visSave()`, `saveNetwork()`

- **webshot, webshot2:** `webshot()`

- **pagedown:** `chrome_print()` with `output`

- **qpdf, pdftools:** `pdf_combine()`, `pdf_subset()`, `pdf_compress()`,
  `pdf_rotate_pages()`, `pdf_overlay_stamp()`, `pdf_convert()` with
  `filenames`

- **knitr, bibtex:** `write_bib()`, `write.bib()`

- **plotly:** `save_image()`

## Maps, grids and networks

- **sf:** `st_write()`, `write_sf()`

- **terra:** `writeRaster()`, `writeVector()`, `writeCDF()`

- **raster:** `writeRaster()`

- **stars:** `write_stars()`

- **tmap:** `tmap_save()`

- **mapsf:** `mf_png()`, `mf_svg()`

- **sp:** `write.asciigrid()`

- **geojsonio:** `geojson_write()`, `topojson_write()`

- **ncdf4, RNetCDF:** `nc_create()`, `create.nc()`

- **igraph:** `write_graph()`

## Functions that save through another package

Recording also works when another package calls one of these functions
for you. That covers, for example, `sjPlot::tab_model()`,
`fixest::etable()`, `pheatmap::pheatmap()`,
`VennDiagram::venn.diagram()`, `r2rtf::write_rtf()`,
`expss::write_labelled_xlsx()` and `datawizard::data_write()`.

A file that is saved under a temporary name and then renamed is listed
under the temporary name. Use the `ignore` argument of
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
to leave out the temporary name, and
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
to record the final one.

## If a function is not listed

If you save with another function, add it with the `extra_hooks`
argument of
[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md)
or wrap the file path in
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md).

Also use
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
when you save through a connection such as
[`gzfile()`](https://rdrr.io/r/base/connections.html), because only file
paths given as text are recorded automatically.

## See also

[`tinytrail()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail.md),
[`tinytrail_write()`](https://tinytrail-r.github.io/tinytrail/reference/tinytrail_write.md)
