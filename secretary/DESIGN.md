# ATRIUM VUI — iPad-first design system (M0)

Primary reference: [Apple HIG for iPadOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-ipados), [Layout](https://developer.apple.com/design/human-interface-guidelines/layout), [Typography](https://developer.apple.com/design/human-interface-guidelines/typography), [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) and [Motion](https://developer.apple.com/design/human-interface-guidelines/motion). Other design systems in the project REFERENCES.md inform comparisons only; do not combine inconsistent token scales.

## Project tokens and layout
- Use system typography; base body 16 CSS px, caption 13, heading 20, title 32; relative font sizing for zoom. Clock uses tabular numbers and a readable weight.
- 4 px spacing base; use 4/8/12/16/20/24/32 for new component gaps/padding. Panel radius 24; controls 12. The CSS variables are the source for new components.
- Dark star-inspired stage, one purple primary action, quiet neutral surfaces. Text main #edf0ff, secondary #aab5d1, primary #ded0ff / #2b1c4c, surface #171f34. Status uses text/shape as well as color.
- Layout: safe-area-aware outer space. Wide (851+ px) stage and information side-by-side, task scene opens a full-width board; narrower portrait/phone reflows vertically. No overall horizontal scroll except kanban inside its panel. Primary actions visible without depending on hover.
- Buttons and controls have a 44 CSS px minimum target (web project convention inspired by HIG; actual iPad point scaling and assistive testing still required). Keyboard focus visible, form labels, status updates announced, no color-only interpretation, reduced motion support.
- Motion communicates actual state changes. The mock board has an allowlisted state change and short spatial transition; reduced motion disables transitions. Live integration must keep pending/confirmed/failed separate and never mark a state as confirmed before the source update succeeds.

## Acceptance
- 1024×768 landscape, 768×1024 portrait, 390×844 compact view; no body overflow, controls and text legible.
- Keyboard/focus, 44px minimum controls, common token use, source labels, clear sample vs connected data. Validate contrast on project colors; system accessibility larger text, Safari and actual older iPad are still to be verified.
- Scene changes change the heading and stage; card status changes show movement/feedback; imported real-like data is read-only in M0.
- Avatar: visually distinguish abstract placeholder, 2D animation and real GLB. Only locally loaded user-authorized assets. No claim that this M0 includes finished character art, real AI calls, Live2D, VOICEVOX, or Notion live integration.

## Spatial VUI refinement
The room is the primary viewport; settings/dashboard must not occupy the main experience. One large actor + original room scenery, small clock and microphone status, objects at room positions, one dialogue caption. On object interaction, a contextual surface opens near that object, then closes on demand; only the affected content is animated. For this mock, pointer cue substitutes for a limb until a rigged approved asset is imported. Real-data state transitions must be confirmed before visual success; mock data is unmistakably labeled.

## M0.1 articulated interaction proxy
The original SVG placeholder and temporary reach overlay show a hand path to the selected object, plus a card carried by the hand until the mock adapter confirms the state. This is a motion proxy, not the approved 3D character. Uploaded still images remain temporary. Mock microphone toggle never requests permission; acknowledgement timers are cancelled on completion and stop. Captions only: no audio output. Both adapter return values and UI labels identify simulation.
