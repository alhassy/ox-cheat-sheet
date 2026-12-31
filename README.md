# Pretty cheat sheets, from Org-mode

We write an ordinary Org file, press `C-c C-e K O`, and get a dense, two-column PDF to print and keep.



[![img](example/goju-ryu-1.png)](https://alhassy.com/goju-ryu-cheat-sheet.pdf)

On the left is some of the source of my [Goju-Ryu Karate cheat sheet](https://alhassy.com/goju-ryu-cheat-sheet); on the right, its first page. Its [one Org file](https://github.com/alhassy/alhassy.github.io/blob/master/goju-ryu-cheat-sheet.org?plain=1) is both a web page and a [PDF](https://alhassy.com/goju-ryu-cheat-sheet.pdf).


## Getting started

We need Emacs, a LaTeX installation with `pdflatex`, and [org-special-block-extras](https://alhassy.com/org-special-block-extras) from MELPA. To draw graphs, we need [Graphviz](https://graphviz.org) too.

```shell
git clone https://github.com/alhassy/ox-cheat-sheet ~/ox-cheat-sheet
```

```emacs-lisp
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/"))
(package-refresh-contents)
(package-install 'org-special-block-extras)

(add-to-list 'load-path "~/ox-cheat-sheet")
(require 'ox-cheat-sheet)
```

Then, in some `karate.org`, write the following and press `C-c C-e K O` to make its PDF and look at it.

```org
#+title: Goju-Ryu Karate
#+author: Musa Al-hassy

* Dachi ---Stance
| Heiko dachi | Natural stance |
| Shiko dachi | Horse stance   |

* Geri ---Kick
/Remember to curl your toes!/
+ Mae Geri :: Front kick
+ Ushiro Geri :: Back kick
```

There's no setup file to include, no submodule, and no LaTeX to write.


## A second example: Org's own markup

[![img](example/org-markup.png)](example/org-markup.org)

Its source is [example/org-markup.org](example/org-markup.org?plain=1). The left column is plain Org. The right column's colours, proof, named equation, picture, and side-by-side text are blocks and links of [org-special-block-extras](https://alhassy.com/org-special-block-extras), all of which work in a cheat sheet.


## It's just Org, read as a cheat sheet

There's no new language to learn: we write the Org we already know, and it's typeset with paper in mind. Lists, tables, links, maths, and emphasis all work as usual; only a few things look different.

| The Org we know          | On a cheat sheet                                                            |
|------------------------ |--------------------------------------------------------------------------- |
| `* Heading`              | A boxed title                                                               |
| `** Heading`             | A horizontal rule; its title is **not** shown                               |
| `*** Heading`            | A bold title, on its own line                                               |
| `**** Heading`           | A bold title, its text following on the same line                           |
| `***** Heading`          | Likewise, in italics                                                        |
| Any deeper heading       | A list item                                                                 |
| `#+latex: \newpage`      | The next column                                                             |
| A heading tagged `:web:` | Nothing: it's for [the web page](#one-file-both-a-web-page-and-a-pdf) alone |

The first five depths are never numbered. The list items are bullets, or numbers if we write `#+options: num:t`.

Moreover, [org-special-block-extras](https://alhassy.com/org-special-block-extras) makes Org's markup work in more places, and so in our cheat sheets too. By way of example, a `<<target>>` names an equation, and the usual `[[link]]` cites it:

```org
\[ a^2 + b^2 = c^2 <<Pythagoras>> \]
By [[Pythagoras]], $c = 5$ when $a = 3$ and $b = 4$.
```

Likewise, `red:text` is a link that colours, `#+begin_graph` draws a list as a picture, and `#+begin_parallel 3 :bar t` sets text in three columns, with `#+columnbreak:` between them. See [every block and link](https://alhassy.com/org-special-block-extras-blocks-and-links).


## Options

An ordinary Org file's `#+title:`, `#+author:`, and `#+date:` are used as they are. All else is optional.

| Keyword                   | Meaning                                                                       | Default               |
|------------------------- |----------------------------------------------------------------------------- |--------------------- |
| `#+cheatsheet_url:`       | The middle of the header                                                      | None                  |
| `#+cheatsheet_author:`    | The left of the header; e.g., `The McMaster Dojo`                             | `#+author:`           |
| `#+cheatsheet_date:`      | The right of the header                                                       | `#+date:`, else today |
| `#+cheatsheet_title:`     | The title, where `\\` starts a new line                                       | `#+title:`            |
| `#+cheatsheet_footer:`    | The foot of each page, in place of its number                                 | Page number           |
| `#+cheatsheet_columns:`   | `1` or `2` columns                                                            | `2`                   |
| `#+cheatsheet_code:`      | `verbatim` for black code, rather than [colourful](#colourful-code-by-minted) | `minted`              |
| `#+cheatsheet_landscape:` | `t`, or `nil` for portrait                                                    | `t`                   |

The title, author, date, and footer may have any Org markup, such as `/emphasis/` and `[[links]]`. A PDF viewer's tab shows the title sans markup.

Any `#+latex_header:` lines of ours come last, and so win over the defaults.

They also fit on one line, as Babel's header arguments do:

```org
#+cheatsheet: :columns 1 :landscape nil :footer "See /my blog/"
```

Values with spaces need quotes, and a `\\` within them is typed `\\\\`. Should a sheet give an option both ways, the longer `#+cheatsheet_columns: 1` wins.


<a id="colourful-code-by-minted"></a>

## Colourful code, by Minted

Code is colourful, and with TeX Live 2025 or newer there's nothing to set up. An older one needs [Pygments](https://pygments.org), and LaTeX's permission to run it:

```emacs-lisp
(setq org-latex-pdf-process
      (make-list 3 "%latex -shell-escape -interaction nonstopmode -output-directory %o %f"))
```

See it at work in our [Java cheat sheet](https://alhassy.com/java-cheat-sheet.pdf). For black code, which never needs any of that, write `#+cheatsheet_code: verbatim`.


## Unicode, by LuaLaTeX

By default, Org uses `pdflatex`, which rejects most symbols, such as `∀` and `⊑`. To write them as they are &mdash;in prose, code, and maths&mdash; we add these lines to the top of our sheet, and need nothing beyond a full TeX Live.

```org
#+latex_compiler: lualatex
#+latex_header: \usepackage{unicode-math}
#+latex_header: \directlua{luaotfload.add_fallback("symbols", {"file:DejaVuSans.ttf:mode=node;"})}
#+latex_header: \setmainfont{Latin Modern Roman}[RawFeature={fallback=symbols}]
#+latex_header: \setmonofont{Latin Modern Mono}[RawFeature={fallback=symbols}]
```

The first is Org's own way to choose LuaLaTeX for one file. The rest say to take any symbol that our usual font lacks from DejaVu Sans.

If we only want a symbol or two, we may stay with `pdflatex` and say how each is drawn:

```org
#+latex_header: \newunicodechar{⊕}{\ensuremath{\oplus}}
```

To see the PDF anew upon each save, see [Automatically Generate PDFs upon Save](https://alhassy.com/automatically-generate-pdfs-upon-save).


<a id="one-file-both-a-web-page-and-a-pdf"></a>

## One file, both a web page and a PDF

A web page wants things that paper doesn't: a badge linking to the PDF, say, or a friendly introduction. Paper has its own wants, such as a note on where to find the web page. So we tag a heading by where it belongs:

```org
#+exclude_tags: noexport pdf

* About this sheet :web:
It also comes as a [[https://alhassy.com/goju-ryu-cheat-sheet.pdf][2-page PDF]].

* Find me online :pdf:
This sheet is also at https://alhassy.com/goju-ryu-cheat-sheet.

* Dachi ---Stance
…
```

| Tag          | Web page | PDF |
|------------ |-------- |--- |
| None         | ✓        | ✓   |
| `:web:`      | ✓        |     |
| `:pdf:`      |          | ✓   |
| `:noexport:` |          |     |

The `#+exclude_tags:` line is Org's own, and only `:pdf:` needs it: it tells every *other* exporter, such as HTML, to omit those headings. Our cheat sheets always show them.

This exporter is about the PDF. For a similar, two-column look on the web page, we add one line amid those that open the file, with a blank line beneath them, thanks to [org-special-block-extras](https://alhassy.com/org-special-block-extras):

```org
#+title: Goju-Ryu Karate
#+parallel: 2

* Dachi ---Stance
…
```

That line acts on every export, the PDF too, whose two columns would each be split in two. So, for now, it's best for a file that's only a web page.


## Links to cheat sheets

In any Org file, `cheat-sheet:Java` is a badge that leads to that cheat sheet: <a href="https://alhassy.com/java-cheat-sheet.pdf"><img src="https://img.shields.io/badge/Java-Cheat%20Sheet-success?logo=coffeescript"></a>. Likewise, `[[cheat-sheet:Java][my notes]]` shows our own words; and a name with spaces or symbols wants the brackets, as in `[[cheat-sheet:F#]]`. In Emacs, we click it to open the sheet, and `C-c C-l cheat-sheet: RET` lists those there are.

To add your own, or to have another in place of one of mine:

```emacs-lisp
(add-to-list 'org-cheat-sheet-links '("Vim" "https://vim.rtorr.com" "vim"))
```

That's a name, an address, and, optionally, a logo from [Simple Icons](https://simpleicons.org). If the address is a PDF, we may follow the logo by the address of the same sheet as a web page; then, on a web page, hovering over the badge offers both, and otherwise only the former.


## My cheat sheets

They're all [on one wall](https://alhassy.com/projects#explanations-we-could-pin-to-a-wall). These use this approach, each being one file that's both a web page and a PDF:

-   [Java](https://alhassy.com/java-cheat-sheet), in [5 pages](https://alhassy.com/java-cheat-sheet.pdf), with plenty of colourful code
-   [Goju-Ryu Karate](https://alhassy.com/goju-ryu-cheat-sheet), in [2 pages](https://alhassy.com/goju-ryu-cheat-sheet.pdf), with graphs
-   [Prophet Muhammad](https://alhassy.com/prophet-muhammad-cheat-sheet), [Imam Ali](https://alhassy.com/imam-ali-cheat-sheet), [Imam Hassan](https://alhassy.com/imam-hassan-cheat-sheet), and [Imam Jaafar](https://alhassy.com/imam-jaafar-cheat-sheet)

The others use the approach below.

Made by others:

-   [Choosing C++ function parameter types](https://github.com/legends2k/cpp-param-ref), by legends2k

*If you make a neat cheat sheet with this, please let me know!*

<details class="code-details" style="padding: 1em; background-color: #e5f5e5; border-radius: 15px; color: hsl(157 75% 20%); font-size: 0.9em; box-shadow: 0.05em 0.1em 5px 0.01em #00000057;">
<summary>

## The old approach, deprecated

</summary>



Until 2027, this repo was called `CheatSheet`: a sheet was a copy of [CheatSheet.org](CheatSheet.org), which had this repo as a submodule and a line `#+include: CheatSheetSetup.org`. **Please use the backend above for new sheets.** Existing sheets keep working, as the old files stay as they are, and GitHub redirects the old address here.

To start a sheet, in the repo it's for:

```shell
git submodule add https://github.com/alhassy/ox-cheat-sheet CheatSheet
cp CheatSheet/CheatSheet.org .
```

Then have `CheatSheet.org` include `CheatSheet/CheatSheetSetup.org`, rather than `CheatSheetSetup.org`. To update the submodule, use `git submodule update --remote`.

-   Its manual is [CheatSheet.pdf](CheatSheet.pdf), or as a [single-column portrait](CheatSheet_Portrait.pdf).
-   If headings such as “\usepackages” appear in your PDF, then add the following, from [org-contrib](https://github.com/emacsmirror/org-contrib), to your Emacs configuration.
    
    ```emacs-lisp
    (require 'ox-extra)
    (ox-extras-activate '(ignore-headlines))
    ```


### Moving an old sheet to the new approach

First, axe its `#+include:` of `CheatSheetSetup.org`. Then:

| Old                                          | New                           |
|-------------------------------------------- |----------------------------- |
| `\def\cheatsheeturl{…}`                      | `#+cheatsheet_url: …`         |
| `\def\cheatsheetcols{1}`                     | `#+cheatsheet_columns: 1`     |
| `\landscapefalse`                            | `#+cheatsheet_landscape: nil` |
| `\eqn{Name}{x = y}`                          | `\[ x = y <<Name>> \]`        |
| `\ref{Name}`                                 | `[[Name]]`                    |
| `#+begin_parallel`, for its bar              | `#+begin_parallel 2 :bar t`   |
| `parallelNB`, `parallel3`, and `parallel3NB` | As they are                   |

A sheet has one or two columns; for more, use `#+begin_parallel 3` within it.


</details>
