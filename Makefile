# Prerequires (Debian):
# - fonts-noto-cjk
# - pandoc
# - texlive-xetex
# - <https://gukhanmun.org/>

# Prerequisites (macOS):
# - basictex
# - homebrew/cask-fonts/font-noto-serif-cjk-kr
# - homebrew/cask-fonts/font-noto-serif-cjk-jp
# - gnu-sed
# - pandoc
# - <https://gukhanmun.org/>
SHELL:=$(shell which bash)
PANDOC:=$(shell which pandoc)
GUKHANMUN:=$(shell which gukhanmun)

languages = en ko ja

mainfont_en = Noto Serif CJK KR
mainfont_ko = Noto Serif CJK KR
mainfont_ja = Noto Serif CJK JP

# XeTeX can select Fedora's variable Noto Serif CJK faces even when the
# static faces are installed. Hide the variable faces for PDF builds.
fedora_static_serif = /usr/share/fonts/google-noto-serif-cjk-fonts/NotoSerifCJK-Regular.ttc
fedora_variable_serif = /usr/share/fonts/google-noto-serif-cjk-vf-fonts/NotoSerifCJK-VF.ttc
ifeq ($(origin FONTCONFIG_FILE),undefined)
ifneq ($(and $(wildcard $(fedora_static_serif)),$(wildcard $(fedora_variable_serif))),)
pdf_fontconfig = xetex-fonts.conf
pdf_env = FONTCONFIG_FILE="$(abspath $(pdf_fontconfig))"
endif
endif

rst_en = rst+smart
rst_ko = rst+smart
rst_ja = rst+smart+east_asian_line_breaks

all: public

public: $(foreach lang,$(languages),public/$(lang)/index.html) $(foreach lang,$(languages),public/$(lang)/resume.pdf) public/index.html

public/index.html: public/en/index.html public/redir.js
	sed 's/<head>/<head><base href="en\/"\/><script src="..\/redir.js"><\/script>/' \
	  public/en/index.html > public/index.html

public/redir.js: redir.js
	cp redir.js public/redir.js

$(foreach lang,$(languages),public/$(lang)/resume.txt): public/%/resume.txt: %.rst
	mkdir -p "`dirname $@`"
	cp $< $@

public/ko/resume.txt: ko.rst
	mkdir -p public/ko/
	$(GUKHANMUN) \
		-f text/plain \
		--require-hanja 洪民憙 \
		--disambiguation off \
		--numerals hangul-phonetic \
		-o public/ko/resume.txt \
		ko.rst

public/style.css: style.css
	mkdir -p public/
	cp style.css public/style.css

$(foreach lang,$(languages),public/$(lang)/index.html): public/%/index.html: public/%/resume.txt public/style.css
	$(PANDOC) \
		--shift-heading-level-by=1 \
		-f $(rst_$*) \
		-t html \
		-s \
		-c ../style.css \
		-M lang=$(shell basename $(shell dirname "$<")) \
		-o $@ $<
	$(foreach lang,$(languages),[[ $(shell basename $(shell dirname "$<")) = "$(lang)" ]] || sed -i 's|</head>|<link rel="alternate" hreflang="$(lang)" href="../$(lang)/"/></head>|' $@;)
	sed -i \
		's|</head>|<link rel="alternate" href="resume.pdf" hreftype="application/pdf" hreflang="$(shell basename $(shell dirname "$<"))"/></head>|' \
		$@

$(foreach lang,$(languages),public/$(lang)/resume.pdf): public/%/resume.pdf: public/%/resume.txt $(pdf_fontconfig)
	$(pdf_env) $(PANDOC) \
		--shift-heading-level-by=1 \
		-f $(rst_$*) \
		--pdf-engine=xelatex \
		--variable=mainfont:"$(mainfont_$*)" \
		--dpi=192 \
		-o $@ $<

clean:
	rm -rf public
