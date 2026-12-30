# Real Estate assets

The [updated 111 Group design](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-3361) reuses 65 original Figma exports, including 56 SVG icons and nine PNG photos. The listing back icon and the detail cover reuse the country back icon and the first listing cover respectively. Native status bars replace the drawn time/signal/battery layers.

SVG root dimensions are preserved by BaseSvgIcon. property_icon_geometry.dart records each root; PropertyStyles resolves the generated asset and original bounds. Callsite slots: country eligibility 13, chevrons 16, search/back 20, advisor 22; listing eligibility/photos/location 13, bed/bath/area 16; detail location 15, metrics 26, eligibility 24, external 13, map pin 22, desk 24, back 20, share 19, photos 15, contact arrow 18. All use wMin and retain their original aspect ratio. The five save icons are retained as original design exports only. The app omits favorites by request.

Photos: country thumbnails 64 square/cover; listing cover 322.053:201.633; detail hero 366.86:275.378. Gallery uses available original images only.

| Local asset | Source frame | Source variable | Original SVG bounds |
|---|---|---|---|
| `assets/icons/png/real_estate/country_greece.png` | `1106:3362` | `imgImage` | PNG photo |
| `assets/icons/png/real_estate/country_uae.png` | `1106:3362` | `imgImage1` | PNG photo |
| `assets/icons/png/real_estate/country_turkiye.png` | `1106:3362` | `imgImage2` | PNG photo |
| `assets/icons/png/real_estate/country_italy.png` | `1106:3362` | `imgImage3` | PNG photo |
| `assets/icons/png/real_estate/country_spain.png` | `1106:3362` | `imgImage4` | PNG photo |
| `assets/icons/svg/real_estate/back.svg` | `1106:3362` | `imgIcon2` | [18.6697, 18.6697] |
| `assets/icons/svg/real_estate/search.svg` | `1106:3362` | `imgIcon3` | [18.6697, 18.6697] |
| `assets/icons/svg/real_estate/greece_eligible.svg` | `1106:3362` | `imgIcon4` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/greece_chevron.svg` | `1106:3362` | `imgIcon5` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/uae_eligible.svg` | `1106:3362` | `imgIcon6` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/uae_chevron.svg` | `1106:3362` | `imgIcon7` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/turkiye_eligible.svg` | `1106:3362` | `imgIcon8` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/turkiye_chevron.svg` | `1106:3362` | `imgIcon9` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/italy_eligible.svg` | `1106:3362` | `imgIcon10` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/italy_chevron.svg` | `1106:3362` | `imgIcon11` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/spain_eligible.svg` | `1106:3362` | `imgIcon12` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/spain_chevron.svg` | `1106:3362` | `imgIcon13` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/advisor.svg` | `1106:3362` | `imgIcon14` | [20.5367, 20.5367] |
| `assets/icons/svg/real_estate/advisor_chevron.svg` | `1106:3362` | `imgIcon15` | [14.9358, 14.9358] |
| `assets/icons/png/real_estate/curve_park.png` | `1106:3482` | `imgImage` | PNG photo |
| `assets/icons/png/real_estate/sea_view.png` | `1106:3482` | `imgImage1` | PNG photo |
| `assets/icons/png/real_estate/acropolis.png` | `1106:3482` | `imgImage2` | PNG photo |
| `assets/icons/png/real_estate/family_house.png` | `1106:3482` | `imgImage3` | PNG photo |
| `assets/icons/svg/real_estate/filters.svg` | `1106:3482` | `imgIcon3` | [14.0023, 14.0023] |
| `assets/icons/svg/real_estate/curve_eligible.svg` | `1106:3482` | `imgIcon4` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/curve_save.svg` | `1106:3482` | `imgIcon5` | [16.8027, 16.8027] |
| `assets/icons/svg/real_estate/curve_photos.svg` | `1106:3482` | `imgIcon6` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/curve_location.svg` | `1106:3482` | `imgIcon7` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/curve_bed.svg` | `1106:3482` | `imgIcon8` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/curve_bath.svg` | `1106:3482` | `imgIcon9` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/curve_area.svg` | `1106:3482` | `imgIcon10` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/sea_eligible.svg` | `1106:3482` | `imgIcon11` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/sea_save.svg` | `1106:3482` | `imgIcon12` | [16.8027, 16.8027] |
| `assets/icons/svg/real_estate/sea_photos.svg` | `1106:3482` | `imgIcon13` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/sea_location.svg` | `1106:3482` | `imgIcon14` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/sea_bed.svg` | `1106:3482` | `imgIcon15` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/sea_bath.svg` | `1106:3482` | `imgIcon16` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/sea_area.svg` | `1106:3482` | `imgIcon17` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/acropolis_eligible.svg` | `1106:3482` | `imgIcon18` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/acropolis_save.svg` | `1106:3482` | `imgIcon19` | [16.8027, 16.8027] |
| `assets/icons/svg/real_estate/acropolis_photos.svg` | `1106:3482` | `imgIcon20` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/acropolis_location.svg` | `1106:3482` | `imgIcon21` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/acropolis_bed.svg` | `1106:3482` | `imgIcon22` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/acropolis_bath.svg` | `1106:3482` | `imgIcon23` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/acropolis_area.svg` | `1106:3482` | `imgIcon24` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/house_save.svg` | `1106:3482` | `imgIcon25` | [16.8027, 16.8027] |
| `assets/icons/svg/real_estate/house_photos.svg` | `1106:3482` | `imgIcon26` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/house_location.svg` | `1106:3482` | `imgIcon27` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/house_bed.svg` | `1106:3482` | `imgIcon28` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/house_bath.svg` | `1106:3482` | `imgIcon29` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/house_area.svg` | `1106:3482` | `imgIcon30` | [14.9358, 14.9358] |
| `assets/icons/svg/real_estate/detail_location.svg` | `1106:3908` | `imgIcon` | [14.0023, 14.0023] |
| `assets/icons/svg/real_estate/detail_bed.svg` | `1106:3908` | `imgIcon1` | [24.2706, 24.2706] |
| `assets/icons/svg/real_estate/detail_bath.svg` | `1106:3908` | `imgIcon2` | [24.2706, 24.2706] |
| `assets/icons/svg/real_estate/detail_area.svg` | `1106:3908` | `imgIcon3` | [24.2706, 24.2706] |
| `assets/icons/svg/real_estate/detail_type.svg` | `1106:3908` | `imgIcon4` | [24.2706, 24.2706] |
| `assets/icons/svg/real_estate/detail_eligible.svg` | `1106:3908` | `imgIcon5` | [22.4037, 22.4037] |
| `assets/icons/svg/real_estate/external.svg` | `1106:3908` | `imgIcon6` | [12.1353, 12.1353] |
| `assets/icons/svg/real_estate/map_pin.svg` | `1106:3908` | `imgIcon7` | [20.5367, 20.5367] |
| `assets/icons/svg/real_estate/property_desk.svg` | `1106:3908` | `imgIcon8` | [22.4037, 22.4037] |
| `assets/icons/svg/real_estate/detail_back.svg` | `1106:3908` | `imgIcon11` | [18.6697, 18.6697] |
| `assets/icons/svg/real_estate/share.svg` | `1106:3908` | `imgIcon12` | [17.7362, 17.7362] |
| `assets/icons/svg/real_estate/detail_save.svg` | `1106:3908` | `imgIcon13` | [18.6697, 18.6697] |
| `assets/icons/svg/real_estate/detail_photos.svg` | `1106:3908` | `imgIcon14` | [14.0023, 14.0023] |
| `assets/icons/svg/real_estate/contact_arrow.svg` | `1106:3908` | `imgIcon15` | [16.8027, 16.8027] |
