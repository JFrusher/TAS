# report/.latexmkrc — `latexmk` in report/ builds main.pdf with LuaLaTeX and biber.
@default_files = ('main.tex');
$pdf_mode = 4;                                    # 4 = lualatex
$lualatex = 'lualatex -interaction=nonstopmode -halt-on-error -file-line-error %O %S';
$bibtex_use = 2;                                  # run biber when needed; delete .bbl on clean
$clean_ext = 'bbl run.xml synctex.gz glsdefs loa lol';
