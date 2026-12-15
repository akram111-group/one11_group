# Searchable dropdowns and selection lists

Country selectors now include a search field above the options in:

- Sign in, signup and UAE PASS signup phone prefixes.
- Account personal details phone prefixes.
- Visa passport, residency and destination countries.
- Calculator nationality.
- Community nationality and community choices.
- Citizenship country selection.

Shared reactive dropdowns automatically enable search for lists of eight or
more options. Country dropdowns explicitly enable it even with fewer options.
Application owner filters enable search when eight or more owners are available.
Short language/theme menus keep their existing presentation. The Real Estate
country browser already has search.

Search matches available English and Arabic names, identifiers and phone
prefixes where supplied. Matching ignores case, surrounding whitespace, Arabic
vowel marks and common alef variants. The clear button restores all options;
no matches shows a translated empty message. Filtering and dismissing do not
change the selected value. Country calling-code rows show country names as well
as flags and prefixes. Closed fields retain their original design.

Selection sheets use lazy option lists and accommodate the keyboard. Citizenship
retains its existing custom country cards, loading/retry states and qualification
action. No additional countries or backend endpoints were introduced.

Validation includes bilingual filtering, clearing, cancellation, disabled
controls, reactive selection and 1,000-option lists on narrow phones, landscape
and tablets at normal and 3× text sizes with the keyboard open. Native search and
selection pass on Samsung and iPhone (`tmp/searchable-selectors-android.log`,
`tmp/searchable-selectors-ios.log`). English and Arabic search labels were
regenerated using `scripts/generate.sh`.

Final regression: **3,020 tests passed**, no failures
(`tmp/searchable-selectors-regression-final.log`). The final focused search/auth
run passes 105 checks, including Arabic spelling normalization
(`tmp/searchable-selectors-focused-final.log`). Static analysis reports no issues
(`tmp/searchable-selectors-analyze-final.log`). The updated normal development
app is installed and running on Samsung; no commit or push was made.
