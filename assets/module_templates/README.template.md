# PlantCare module draft template

This archive is an authoring template, not an installable PlantCare module.

- `manifest.template.json` is intentionally incomplete; it has no final
  checksums or publisher signature.
- The model and dataset are not available. Do not add a diagnosis feature or
  create a placeholder model.
- Candidate conditions are unverified and are not diagnosis classes.
- Complete each guide with traceable `source_ids` and expert review metadata.
- Run `dart run tool\validate_plant_module_drafts.dart --release` from the
  PlantCare project after filling the guide files.
- Generate a production `manifest.json`, checksums, and trusted publisher
  signature only after all content and review gates pass.
