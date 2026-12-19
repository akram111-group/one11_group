# Authentication input direction

Sign in, Create account and UAE PASS signup use left-to-right email, password
and phone fields in both English and Arabic. Entered text is left-aligned;
leading icons remain on the left and password visibility buttons remain on the
right. The phone country prefix remains to the left of the number. Translated
labels, messages and the surrounding page retain their app language.

Password direction is identical while hidden or revealed. Email and password
values are submitted unchanged. Phone fields normalize Arabic-Indic and Persian
digits to ASCII before the existing digit-only and length formatters, preserving
selection offsets. Email, phone and password keyboard types and autofill hints
remain appropriate to their respective fields.

The shared text-field component uses an LTR decoration/layout only when a caller
explicitly requests LTR. Name and other ordinary text fields continue to inherit
the page direction. The password component consistently uses LTR.

Thirteen dedicated checks cover all three screens, both languages/themes,
revealed passwords, phone prefix placement, digit conversion and cursor offsets.
Existing authentication layout/behaviour checks also pass. Native verification
uses synthetic values without submitting a login or registration.

Final results: all 3,033 regression checks pass (`tmp/auth-direction-regression.log`),
including the 13 new cases (`tmp/auth-direction-focused.log`). The six native
screen/language combinations pass on Samsung and iPhone
(`tmp/auth-direction-android.log`, `tmp/auth-direction-ios.log`). Static analysis
is clean (`tmp/auth-direction-analyze-final.log`).
