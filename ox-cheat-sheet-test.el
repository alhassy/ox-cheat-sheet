;;; ox-cheat-sheet-test.el --- ERT tests for ox-cheat-sheet  -*- lexical-binding: t; -*-

;; emacs --batch -f package-initialize -L . -l ox-cheat-sheet-test.el -f ert-run-tests-batch-and-exit

;;; Code:

(require 'ert)
(require 'ox-cheat-sheet)
(require 'ox-md)

(defun cs--tex (&rest lines)
  "Returns the LaTeX that Org LINES export to."
  (with-temp-buffer
    (insert (string-join lines "\n"))
    (org-mode)
    (org-export-as 'cheat-sheet)))

(ert-deftest cs-header-says-what-the-options-do ()
  "Checks that each header option appears on the page, and that a title may span lines."
  (let ((tex (cs--tex "#+title: Karate CheatSheet" "#+author: Musa" "#+cheatsheet_author: The Dojo" "#+cheatsheet_date: March 24, 2019"
                      "#+cheatsheet_url: https://alhassy.com/x" "#+cheatsheet_title: Karate \\\\ Cheat Sheet")))
    (should (string-search "The Dojo \\hfill {\\tiny\\url{https://alhassy.com/x}} \\hfill March 24, 2019" tex))
    (should (string-search "Karate \\\\[\\medskipamount]\nCheat Sheet" tex))
    (should (string-search "pdftitle={Karate CheatSheet}" tex))))

(ert-deftest cs-header-has-org-markup ()
  "Checks that the header's text and either title have Org's markup, and that the PDF's own title has none."
  (org-special-block-extras-mode +1)
  (dolist (key '("title" "cheatsheet_title"))
    (let ((tex (cs--tex (format "#+%s: /Go/ *fast* & [[https://gnu.org][=far=]] \\\\ red:now" key)
                        "#+cheatsheet_author: The /Dojo/" "#+cheatsheet_date: *Now*")))
      (should (string-search "\\emph{Go} \\textbf{fast} \\& \\href{https://gnu.org}{\\texttt{far}} \\\\[\\medskipamount]" tex))
      (should (string-search "pdftitle={Go fast \\& far now}" tex))
      (should (string-search "The \\emph{Dojo} \\hfill" tex))
      (should (string-search "\\hfill \\textbf{Now}" tex)))))

(ert-deftest cs-header-has-defaults ()
  "Checks that the header falls back to the author, the date, else today, and the title."
  (let ((tex (cs--tex "#+title: Karate" "#+author: Musa")))
    (should (string-search "Musa \\hfill" tex))
    (should (string-search "\\hfill \\today" tex))
    (should (string-search "\\large\\bf Karate" tex)))
  (should (string-search "\\hfill March 24, 2019" (cs--tex "#+title: Karate" "#+date: March 24, 2019")))
  (should (string-search "\\hfill Now" (cs--tex "#+title: Karate" "#+date: March 24, 2019" "#+cheatsheet_date: Now"))))

(ert-deftest cs-footer-replaces-the-page-number ()
  "Checks that a footer, whose markup is Org's, sits in place of the page number, which is there by default."
  (skip-unless (and (executable-find "pdflatex") (executable-find "pdftotext")))
  (cl-flet ((lines (footer)
              (let ((default-directory (file-name-as-directory (make-temp-file "cs" t)))
                    (org-latex-pdf-process '("pdflatex -interaction nonstopmode -halt-on-error -output-directory %o %f")))
                (with-temp-file "a.org" (insert footer "#+title: A\n#+cheatsheet_date: Now\nHi\n"))
                (with-current-buffer (find-file-noselect "a.org") (org-cheat-sheet-export-to-pdf))
                (split-string (shell-command-to-string "pdftotext a.pdf -") "[\n\f]+" t))))
    (should (member "1" (lines "")))
    (let ((page (lines "#+cheatsheet_footer: By /[[https://alhassy.com][Musa]]/\n")))
      (should (member "By Musa" page))
      (should-not (member "1" page)))))

(ert-deftest cs-columns-and-orientation ()
  "Checks that the paper is as asked, and that three columns are an error."
  (should (string-search "[11pt,letterpaper,landscape,twocolumn]{article}" (cs--tex "Hi")))
  (should (string-search "[11pt,letterpaper]{article}" (cs--tex "#+cheatsheet_columns: 1" "#+cheatsheet_landscape: nil" "Hi")))
  (should-error (cs--tex "#+cheatsheet_columns: 3" "Hi") :type 'user-error))

(ert-deftest cs-options-on-one-line ()
  "Checks that `#+cheatsheet: :key value …' is as good as a keyword each, that those win, and that a typo is an error."
  (cl-flet ((sheet (&rest lines) (replace-regexp-in-string "{sec:[^}]*}" "" (apply #'cs--tex (append lines '("* Hi" "#+begin_src C" "x" "#+end_src"))))))
    (let ((long '("#+cheatsheet_columns: 1" "#+cheatsheet_landscape: nil" "#+cheatsheet_code: verbatim" "#+cheatsheet_date: Now"
                  "#+cheatsheet_author: The /Dojo/" "#+cheatsheet_url: https://alhassy.com/x" "#+cheatsheet_title: A \\\\ *B*"
                  "#+cheatsheet_footer: See [[https://gnu.org][GNU: the site]]")))
      (should (equal (apply #'sheet long)
                     (sheet "#+cheatsheet: :columns 1 :landscape nil :code verbatim :date Now :author \"The /Dojo/\""
                            "#+cheatsheet: :url https://alhassy.com/x :title \"A \\\\\\\\ *B*\""
                            "#+cheatsheet: :footer \"See [[https://gnu.org][GNU: the site]]\"")))
      (should (equal (apply #'sheet long) (apply #'sheet "#+cheatsheet: :columns 2 :code minted" long)))))
  (should-error (cs--tex "#+cheatsheet: :column 1" "Hi") :type 'user-error))

(ert-deftest cs-web-headings-are-omitted ()
  "Checks that headings tagged :web: or :noexport: stay off the paper, and others don't."
  (let ((tex (cs--tex "* Online :web:" "badge" "* Hidden :noexport:" "secret" "* Kata" "forms")))
    (should-not (string-match-p "badge\\|secret" tex))
    (should (string-search "\\section*{Kata}" tex))))

(ert-deftest cs-web-and-pdf-headings ()
  "Checks that one file has headings for its web page alone, for its PDF alone, for both, and for neither."
  (let ((file '("#+exclude_tags: noexport pdf" "* A :web:" "webbish" "* B :pdf:" "papery" "* C" "shared" "* D :noexport:" "secret")))
    (cl-flet ((shown (text) (seq-filter (lambda (it) (string-search it text)) '("webbish" "papery" "shared" "secret"))))
      (should (equal '("papery" "shared") (shown (apply #'cs--tex file))))
      (should (equal '("webbish" "shared")
                     (shown (with-temp-buffer (insert (string-join file "\n")) (org-mode) (org-export-as 'html))))))))

(ert-deftest cs-unicode-by-the-readme ()
  "Checks that the README's LuaLaTeX lines typeset symbols as typed, in prose, code, examples, and maths."
  (skip-unless (and (executable-find "lualatex") (executable-find "pdftotext")))
  (let* ((readme (expand-file-name "README.org" (file-name-directory (locate-library "ox-cheat-sheet"))))
         (setup (with-temp-buffer (insert-file-contents readme)
                                  (re-search-forward "^,?#\\+latex_compiler: lualatex\n\\(,?#\\+latex_header:.*\n\\)+")
                                  (replace-regexp-in-string "^," "" (match-string 0))))
         (default-directory (file-name-as-directory (make-temp-file "cs" t))))
    (with-temp-file "a.org" (insert setup "* Sets\n∀ x ∈ ℕ ⇒ x ⊑ y\n\n=λ → ⟨α⟩=\n\n: x ⊔ y ≡ z\n\n$a ≤ b$\n"))
    (with-current-buffer (find-file-noselect "a.org") (org-cheat-sheet-export-to-pdf))
    (let ((page (shell-command-to-string "pdftotext a.pdf -")))
      (mapc (lambda (symbol) (should (string-search (string symbol) page))) "∀∈ℕ⇒⊑λ→⟨α⟩⊔≡≤"))))

(ert-deftest cs-parallel-blocks ()
  "Checks that each old name has its number of columns and bar, and that both kinds of column break work."
  (org-special-block-extras-mode +1)
  (dolist (it '(("parallel" 0 2) ("parallel 2 :bar t" 2 2) ("parallelNB" 0 2) ("parallel3" 2 3) ("parallel3NB" 0 3)))
    (pcase-let* ((`(,begin ,bar ,cols) it) (end (car (split-string begin))))
      (dolist (break '("#+columnbreak:" "#+latex: \\columnbreak"))
        (let ((tex (cs--tex (concat "#+begin_" begin) "left" "" break "right" (concat "#+end_" end))))
          (should (string-search (format "{\\columnseprule}{%s pt}" bar) tex))
          (should (string-search (format "\\begin{multicols}{%s}" cols) tex))
          (should (string-match-p "left[ \n]*\\(?:\\\\par\\)?\\\\columnbreak[ \n]*right" tex)))))))

(ert-deftest cs-code-is-coloured ()
  "Checks that Minted typesets code, unless asked not to, and isn't even loaded by a sheet without code."
  (let ((code '("#+begin_src C" "int n;" "#+end_src")))
    (let ((tex (apply #'cs--tex code)))
      (should (string-search "\\usepackage{minted}" tex))
      (should (string-search "\\begin{minted}[]{c}" tex)))
    (should (string-search "\\usepackage{minted}" (cs--tex "Inline src_C[:exports code]{int n;} code.")))
    (should-not (string-search "mint" (apply #'cs--tex "#+cheatsheet_code: verbatim" code)))
    (should-not (string-search "mint" (cs--tex "No code.")))))

(ert-deftest cs-extras-need-no-setup ()
  "Checks that a sheet may use the extras with their mode off, and that it's off again after."
  (skip-unless (and (executable-find "pdflatex") (executable-find "pdftotext") (executable-find "dot")))
  (org-special-block-extras-mode -1)
  (let* ((default-directory (file-name-as-directory (make-temp-file "cs" t)))
         (org-latex-pdf-process '("pdflatex -shell-escape -interaction nonstopmode -halt-on-error -output-directory %o %f")))
    (copy-file (expand-file-name "example/org-markup.org" (file-name-directory (locate-library "ox-cheat-sheet"))) "a.org")
    ;; Should LaTeX fail, we say why: its first error, and the lines after it.
    (ert-info ((lambda () (with-current-buffer "*Org PDF LaTeX Output*"
                            (goto-char (point-min))
                            (if (re-search-forward "^!\\|[Ee]rror:" nil t)
                                (buffer-substring (line-beginning-position) (min (point-max) (+ (point) 700)))
                              (buffer-substring (max (point-min) (- (point-max) 700)) (point-max))))))
      (condition-case err
          (with-current-buffer (find-file-noselect "a.org") (org-cheat-sheet-export-to-pdf))
        (error (ert-fail err))))
    (should-not org-special-block-extras-mode)
    (let ((text (shell-command-to-string "pdftotext a.pdf -")))
      (should (string-search "Boil water" text))
      (should-not (string-search "What You Get" text)))))

(ert-deftest cs-example-typesets ()
  "Checks that LaTeX typesets a sheet as a landscape letter page, sans errors."
  (skip-unless (and (executable-find "pdflatex") (executable-find "pdfinfo")))
  (let* ((default-directory (file-name-as-directory (make-temp-file "cs" t)))
         (org-latex-pdf-process '("pdflatex -interaction nonstopmode -halt-on-error -output-directory %o %f")))
    (with-temp-file "a.org" (insert "#+title: A\n* Kata\n#+begin_parallel\n| a | b |\n\n| c | d |\n#+end_parallel\n+ 6ᵗʰ\n\n** Rule\n"))
    (with-current-buffer (find-file-noselect "a.org") (org-cheat-sheet-export-to-pdf))
    (should (string-match-p "Page size: +792 x 612" (shell-command-to-string "pdfinfo a.pdf")))))

(ert-deftest cs-headings-look-alike-numbered-or-not ()
  "Checks that `num:nil', whence Org writes \\section*, leaves a sheet's text as is."
  (skip-unless (and (executable-find "pdflatex") (executable-find "pdftotext")))
  (cl-flet ((text (num)
              (let ((default-directory (file-name-as-directory (make-temp-file "cs" t)))
                    (org-latex-pdf-process '("pdflatex -interaction nonstopmode -halt-on-error -output-directory %o %f")))
                (with-temp-file "a.org" (insert (format "#+options: num:%s\n#+title: A\n#+cheatsheet_date: Now\n* Kata\nHi\n** Rule\nBye\n*** Three\nc\n**** Four\nd\n***** Five\ne\n" num)))
                (with-current-buffer (find-file-noselect "a.org") (org-cheat-sheet-export-to-pdf))
                (shell-command-to-string "pdftotext -layout a.pdf -"))))
    (should (equal (text "t") (text "nil")))
    (should (string-search "Kata" (text "nil")))
    (should-not (string-search "Rule" (text "nil")))
    (dolist (it '("^ *Three *$" "^ *Four +d *$" "^ *Five +e *$")) (should (string-match-p it (text "t"))))
    (should-not (string-search "*" (text "nil")))))

(ert-deftest cs-doc-links-are-words-sans-a-glossary ()
  "Checks that a `doc:' link is its words on paper, or a link into the glossary if the sheet prints one."
  (org-special-block-extras-mode +1)
  (let ((tex (cs--tex "Use [[doc:mapcar][~mapcar~]], or doc:car.")))
    (should (string-search "Use \\texttt{mapcar}, or car." tex))
    (should-not (string-search "glossary" tex)))
  (should (string-search "\\hyperref[o-glossary-car]{car}" (cs--tex "See doc:car." "" "#+print_glossary:"))))

(ert-deftest cs-links-lead-to-their-sheets ()
  "Checks that cheat-sheet:NAME, however NAME is spelled, is a badge in HTML, and words in LaTeX; and that we may add to them."
  (cl-flet ((html (org) (org-export-string-as org 'html t)) (latex (org) (org-export-string-as org 'latex t)))
    (dolist (it '("cheat-sheet:Java" "cheat-sheet:java" "cheat-sheet:JAVA" "[[cheat-sheet:Java]]"))
      (should (string-match-p "<a href=\"https://alhassy.com/java-cheat-sheet.pdf\"[^>]*><img [^>]*img.shields.io/badge/Java-Cheat%20Sheet-success" (html it)))
      (should (string-search "\\href{https://alhassy.com/java-cheat-sheet.pdf}{Java cheat sheet}" (latex it))))
    (should (string-search "<i>words</i></a>" (html "[[cheat-sheet:goju_ryu][/words/]]")))
    (should (string-search "{F\\# cheat sheet}" (latex "See [[cheat-sheet:F#]].")))
    (should (string-search "CatsCheatSheet" (html "[[cheat-sheet:Category Theory]]")))
    ;; Hovering offers the web page of a sheet that has one.
    (should (string-search "colourful PDF; or <a href=\"https://alhassy.com/elisp-cheat-sheet\">see it as HTML</a>.</template>" (html "cheat-sheet:elisp")))
    (should (string-search "colourful PDF.</template>" (html "[[cheat-sheet:Agda][notes]]")))
    (should (string-search "Click to see it as a web page.</template>" (html "cheat-sheet:Vue")))
    (should-not (string-search "template" (org-export-string-as "cheat-sheet:Java" 'md t))) ; GitHub would show it as prose.
    (let ((org-cheat-sheet-links (cons '("Vim" "https://vim.rtorr.com") org-cheat-sheet-links)))
      (should (string-search "href=\"https://vim.rtorr.com\"" (html "cheat-sheet:vim"))))
    (should (string-search "which has Agda, AngularJS, "
                           (cadr (should-error (org--cheat-sheet-link "Nope" nil 'html) :type 'user-error))))))

(provide 'ox-cheat-sheet-test)
;;; ox-cheat-sheet-test.el ends here
