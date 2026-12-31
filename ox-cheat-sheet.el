;;; ox-cheat-sheet.el --- Org-mode exporter → printable cheat-sheet PDF  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Musa Al-hassy
;; Author: Musa Al-hassy <alhassy@gmail.com>
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.2") (org "9.8") (org-special-block-extras "26.11.14"))
;; Keywords: outlines, tex, cheatsheet
;; URL: https://github.com/alhassy/ox-cheat-sheet

;;; Commentary:
;;
;; An Org-mode export backend for printable PDF cheat sheets.  Their look is that of our 2019 sheets: landscape letter
;; paper, two columns, boxed headings, and a header with the #+AUTHOR, a URL, and the #+DATE.
;;
;; An Org file needs no LaTeX setup, nor an #+include: of CheatSheetSetup.org; all of these are optional:
;;
;;   #+CHEATSHEET_AUTHOR: The McMaster Dojo                       ← header's left;  default: #+AUTHOR
;;   #+CHEATSHEET_URL:    https://alhassy.com/goju-ryu-cheat-sheet ← header's middle; default: none
;;   #+CHEATSHEET_DATE:   March 24, 2019                          ← header's right; default: #+DATE, else today
;;   #+CHEATSHEET_TITLE:  Goju-Ryu Karate \\ Cheat Sheet          ← a \\ starts a line; default: #+TITLE
;;   #+CHEATSHEET_FOOTER: See /[[https://alhassy.com][my blog]]/  ← default: the page number
;;   #+CHEATSHEET_COLUMNS: 2                                      ← 1 or 2 columns
;;   #+CHEATSHEET_LANDSCAPE: t                                    ← or nil
;;   #+CHEATSHEET_CODE:   minted                                  ← or verbatim, for black code
;;
;; Or, on one line, as for Babel's header arguments:
;;
;;   #+CHEATSHEET: :columns 1 :landscape nil :footer "See /my blog/"
;;
;; Those of text, and #+TITLE, may have any Org markup; a PDF viewer's tab shows the title sans markup.
;;
;; To typeset symbols such as ∀ and ⊑ as typed, use LuaLaTeX with a fallback font; see the README's “Unicode”.
;;
;; + `*' is a boxed heading; `**', a horizontal rule, sans title; `***', a bold title; `****', a bold title that its text
;;   follows on the same line; `*****', likewise in italics; and any deeper heading, a list item.
;; + `#+latex: \newpage' starts the next column.
;; + Every block and link of `org-special-block-extras' works: `#+begin_parallel 3 :bar t' for columns, with `#+columnbreak:'
;;   between them; `#+begin_graph', `#+begin_math', `red:text', `kbd:C-x_C-s', and so on.
;; + `parallel3', `parallelNB', and `parallel3NB' are our old names for some `parallel' blocks, NB being “no bar”.
;; + `\[ x = y <<Name>> \]' is an equation named Name, which `[[Name]]' cites; that's of `org-special-block-extras' too.
;; + A heading tagged :web: is for the web alone, and so is omitted.  Conversely, one tagged :pdf: is for the PDF alone,
;;   provided the file has `#+exclude_tags: noexport pdf', which tells the other exporters to omit it.
;;
;; Usage: M-x org-cheat-sheet-export-to-pdf, or C-c C-e K K; or K O, to also open it.

;;; Code:

(require 'ox-latex)
(require 'org-special-block-extras)
(require 'org-graph-block) ; Opt-in there, as drawing needs Graphviz.

(org-export-define-derived-backend 'cheat-sheet 'latex
  :menu-entry
  '(?K "Export to Cheat Sheet PDF"
       ((?K "To file" org-cheat-sheet-export-to-pdf)
        (?O "To file & open" (lambda (a s v b) (org-open-file (org-cheat-sheet-export-to-pdf a s v b))))))
  :translate-alist '((template . org-cheat-sheet--template))
  :filters-alist '((:filter-options . (org-cheat-sheet--read-options org-cheat-sheet--omit-web)))
  :options-alist
  '((:cheatsheet           "CHEATSHEET"           nil nil space)
    (:cheatsheet-author    "CHEATSHEET_AUTHOR"    nil nil parse)
    (:cheatsheet-url       "CHEATSHEET_URL"       nil nil t)
    (:cheatsheet-date      "CHEATSHEET_DATE"      nil nil parse)
    (:cheatsheet-title     "CHEATSHEET_TITLE"     nil nil parse)
    (:cheatsheet-footer    "CHEATSHEET_FOOTER"    nil nil parse)
    (:cheatsheet-columns   "CHEATSHEET_COLUMNS"   nil nil t)
    (:cheatsheet-landscape "CHEATSHEET_LANDSCAPE" nil nil t)
    (:cheatsheet-code      "CHEATSHEET_CODE"      nil nil t)
    (:headline-levels nil "H" 5)
    (:section-numbers nil "num" nil)
    (:with-drawers nil "d" nil)))

(defun org-cheat-sheet--omit-web (info _backend)
  "Returns the export options INFO, whereby headings tagged :web: are omitted, and those tagged :pdf: never are.
So a file whose #+EXCLUDE_TAGS: has pdf keeps those headings off its web page alone."
  (plist-put info :exclude-tags (cons "web" (remove "pdf" (plist-get info :exclude-tags)))))

(defun org-cheat-sheet--read-options (info _backend)
  "Returns the export options INFO, whereby `#+CHEATSHEET: :KEY VALUE …' is short for a `#+CHEATSHEET_KEY: VALUE' each.
The latter win, should a file have both.  Options that neither gives have their defaults."
  (let ((texts '(:author :date :title :footer)) (others '(:url :columns :landscape :code)))
    (pcase-dolist (`(,key . ,value) (org-babel-parse-header-arguments (or (plist-get info :cheatsheet) "") 'no-eval))
      (unless (memq key (append texts others))
        (user-error "#+CHEATSHEET: has no %s; it has %s" key (mapconcat #'symbol-name (append texts others) ", ")))
      (let ((option (intern (format ":cheatsheet-%s" (substring (symbol-name key) 1)))) (value (format "%s" value)))
        (unless (plist-get info option)
          (setq info (plist-put info option (if (not (memq key texts)) value
                                              (org-element-parse-secondary-string
                                               value (org-element-restriction 'keyword)))))))))
  (pcase-dolist (`(,option . ,default) '((:cheatsheet-columns . "2") (:cheatsheet-landscape . "t") (:cheatsheet-code . "minted")))
    (unless (plist-get info option) (setq info (plist-put info option default))))
  (plist-put info :latex-src-block-backend (intern (plist-get info :cheatsheet-code))))

(defconst org-cheat-sheet--preamble "\
\\usepackage[margin=0.5in]{geometry}
\\usepackage{lmodern,multicol,enumitem,newunicodechar}
\\usepackage[dvipsnames]{xcolor}
\\definecolor{darkgreen}{rgb}{0.0, 0.3, 0.1}
\\definecolor{darkblue}{rgb}{0.0, 0.1, 0.3}
\\hypersetup{colorlinks,linkcolor=darkblue,citecolor=darkblue,urlcolor=darkgreen}
\\newunicodechar{ᵗ}{\\textsuperscript{t}}
\\newunicodechar{ʰ}{\\textsuperscript{h}}
\\setlength{\\parindent}{0pt}
\\def\\labelitemi{$\\diamond$}
\\def\\labelitemii{$\\circ$}
\\def\\labelitemiii{$\\star$}
\\setlist[itemize]{itemsep=2pt,topsep=0pt,parsep=0pt,partopsep=0pt}
\\setlist[description]{itemsep=0.3em,topsep=0pt,parsep=0pt,partopsep=0pt}
\\def\\room{\\vspace{0.5em}}
\\setlength{\\abovedisplayskip}{5pt}
\\setlength{\\belowdisplayskip}{2pt}
\\makeatletter
\\renewcommand\\section{\\@ifstar\\sheet@section\\sheet@section} % Starred or not, a heading is boxed.
\\newcommand\\sheet@section[1]{\\@startsection{section}{1}{0ex}{-3.5ex \\@plus -1ex \\@minus -.2ex}{-1em}%
  {\\color{black}\\normalfont\\bfseries}*{\\fbox{#1} \\vspace{1ex}\\newline}}
\\renewcommand\\subsection{\\@ifstar\\sheet@rule\\sheet@rule}
\\newcommand\\sheet@rule[1]{\\par\\room \\hrule \\vspace{0.8em}}
\\setcounter{secnumdepth}{0}
\\renewcommand\\subsubsection{\\@startsection{subsubsection}{3}{0pt}{1.5ex}{0.5ex}{\\bfseries}}
\\renewcommand\\paragraph{\\@startsection{paragraph}{4}{0pt}{1ex}{-1em}{\\bfseries}}
\\renewcommand\\subparagraph{\\@startsection{subparagraph}{5}{0pt}{1ex}{-1em}{\\itshape}}
\\makeatother
"
  "The LaTeX packages and commands that make our look.
The document's own #+LATEX_HEADER: lines come after, so they win.")

;; Our old LaTeX environments, whose names sheets may still use, in any case, such as parallelNB.
(org-defblock parallel3 (&context raw-contents)
  "Sets text in three columns, with a bar between them; it's `parallel 3 :bar t'."
  (org-thread-blockcall raw-contents (parallel 3 :bar t)))

(org-defblock parallelnb (&context raw-contents)
  "Sets text in two columns, sans bar; it's `parallel'."
  (org-thread-blockcall raw-contents (parallel 2)))

(org-defblock parallel3nb (&context raw-contents)
  "Sets text in three columns, sans bar; it's `parallel 3'."
  (org-thread-blockcall raw-contents (parallel 3)))

(defun org-cheat-sheet--template (contents info)
  "Returns the whole LaTeX document around CONTENTS.
INFO's CHEATSHEET_ options say what its header and columns are."
  (let* ((cols (plist-get info :cheatsheet-columns))
         (title (org-title-break-lines (or (plist-get info :cheatsheet-title) (plist-get info :title))))
         (header (or (plist-get info :latex-header) "")))
    (unless (member cols '("1" "2")) (user-error "#+CHEATSHEET_COLUMNS: is 1 or 2, not %s" cols))
    (setq info (org-combine-plists
                info
                (list :latex-class "article"
                      :latex-class-options (format "[11pt,letterpaper%s%s]"
                                                   (if (equal (plist-get info :cheatsheet-landscape) "nil") "" ",landscape")
                                                   (if (equal cols "2") ",twocolumn" ""))
                      :latex-header
                      (concat org-cheat-sheet--preamble
                              ;; Only if there's code, as an older TeX needs extra setup to load it.
                              (when (string-match-p "\\\\begin{minted}\\|\\\\mint" contents) "\\usepackage{minted}\n")
                              header))))
    (concat (org-latex--insert-compiler info) ; Whence `org-latex-compile' heeds #+LATEX_COMPILER:.
            (org-latex-make-preamble info)
            (format "\\hypersetup{pdftitle={%s}}\n" (org-latex-plain-text
                                                 (org-title-plain-text (or (plist-get info :title) title)) info))
            "\\begin{document}\n\\fontsize{9}{10}\\selectfont\n"
            (when-let* ((footer (plist-get info :cheatsheet-footer)))
              (format "\\makeatletter\\def\\@oddfoot{\\fontsize{9}{10}\\selectfont\\hfil %s\\hfil}\\let\\@evenfoot\\@oddfoot\\makeatother\n"
                      (org-export-data footer info)))
            (format "\\noindent %s \\hfill {\\tiny\\url{%s}} \\hfill %s\n\\hrule\n\\vspace{1em}\n"
                    (org-export-data (or (plist-get info :cheatsheet-author) (plist-get info :author)) info)
                    (or (plist-get info :cheatsheet-url) "")
                    (if-let* ((date (or (plist-get info :cheatsheet-date) (plist-get info :date)))) (org-export-data date info) "\\today"))
            (format "{\\center \\large\\bf %s \\\\ }\n\n\\addvspace{\\medskipamount}\n"
                    (string-replace "\\\\\n" "\\\\[\\medskipamount]\n" (org-export-data title info)))
            contents
            "\\end{document}\n")))

;;;###autoload
(defun org-cheat-sheet-export-to-pdf (&optional async subtreep visible-only body-only ext-plist)
  "Exports the current Org buffer to a cheat-sheet PDF beside it.
Returns the PDF's name.  `org-special-block-extras-mode' is on meanwhile."
  (interactive)
  (let ((off? (not org-special-block-extras-mode)))
    (when off? (org-special-block-extras-mode +1))
    (unwind-protect
        (org-export-to-file 'cheat-sheet (org-export-output-file-name ".tex" subtreep)
          async subtreep visible-only body-only ext-plist #'org-latex-compile)
      (when off? (org-special-block-extras-mode -1)))))

(provide 'ox-cheat-sheet)
;; `org-defblock' expands to unused variables and wide docstrings, whence:
;; Local Variables:
;; byte-compile-warnings: (not lexical docstrings)
;; End:
;;; ox-cheat-sheet.el ends here
