# Rebuild One Prediction After a Single Pass

The source loads the [official JMLR style](https://github.com/JmlrOrg/jmlr-style-file/blob/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty) with its preprint option. This is an independent manuscript. The style does not imply submission, acceptance or endorsement.

Use the unmodified [jmlr2e.sty](https://raw.githubusercontent.com/JmlrOrg/jmlr-style-file/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty) in the same directory as the main source. The distribution excludes the style. Download it from that pinned URL or use get_style.py below. Preserve LF line endings. Its SHA-256 is `a430a875d561235951800e4e21d2631e18ddf0b369646ec276f43ea5080f27c3`. The upstream file retains its own notices. The [AI4Math 2.0 MIT notice](STYLE-LICENSE) covers the build helpers and blank starter. See the [README](README.md#attribution-and-terms) for the manuscript, figure and other terms.

Use a clean copy with Python 3.11 or newer and Tectonic 0.17.0 on PATH. First check the distributed files. The paper check fetches the style in a temporary directory when needed, regenerates the vector figure from the saved logs, compiles the manuscript and checks both PDFs. It does not retrain any model.

~~~sh
python -m pip install -r requirements-paper.txt
python -B verify.py --paper
~~~

To keep the output, run these commands in a separate copy. The figure uses the archived counts in pilot.log, both sets of medians in comparisons.log and the Vera fonts supplied with ReportLab 4.4.9. The two generated files replace contrast.pdf and paper.pdf in that copy. The build uses a fixed default SOURCE_DATE_EPOCH of 1797984000 for the release. Other engine versions, dependencies or environment overrides may change the PDF bytes.

~~~sh
python -B get_style.py
python -B figure.py
python -B build.py
python -B check_pdf.py
~~~

The style helper checks the pinned SHA-256 before writing a missing file and never overwrites an existing one. Tectonic may fetch missing TeX components on the first run. With the style in place and the cache populated, use `python -B build.py --cached` or `python -B verify.py --paper --cached` offline. Compilation uses an isolated build directory. Inspect the rendered pages for formula breaks, figures and citations. The checks cannot establish mathematical correctness.

The [version 1.0.0 archive](https://github.com/Myles-AI-Research/query-replay/releases/tag/v1.0.0) includes the original Typst toolchain instructions, figure and checksums. Use that version for historical reproduction.
