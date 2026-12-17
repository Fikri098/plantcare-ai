# ML Artifact Intake - Stage 1

Status: 2026-12-17. This inventory records what was found and staged for the
rice pilot. No production model or Indonesian field test set is present yet.

## Staged rice image source

The source archive is from the public [Zenodo record](https://doi.org/10.5281/zenodo.21140529),
which is cited by the peer-reviewed [PLOS ONE article](https://doi.org/10.1371/journal.pone.0356383).
The record declares CC BY 4.0. The article describes a self-collected rice-leaf
dataset from Bangladesh and also states that its authors' self-collected images
are available through Zenodo.

- Archive: `ml_data/rice/source_archives/iot-rice-mobilenet-v1.0.0.zip`
- Extracted images: `ml_data/rice/raw/iot-rice-mobilenet/images/`
- Archive size: 90,721,622 bytes
- Archive MD5: `5bb79eded96d51eb57e99e92b32095ed` (matches Zenodo record)
- Archive SHA-256: `a98b01408f6162d1b49d6d372561c9586536a97e849aede33c7675cfbec90fb2`
- Extracted: 773 images, 90,176,404 bytes
- Classes: bacterial leaf blight (116), brown spot (190), healthy (110), leaf
  blast (133), leaf scald (107), narrow brown spot (117)
- Annotation: the source article/repository reports agricultural verification;
  PlantCare AI has not independently re-reviewed those annotations.

This is an **exploratory training/validation candidate only**. It is not a
production test set: the images are from Bangladesh, and the archive does not
provide an Indonesian field holdout or grouping metadata to prove independent
plant/plot splits. The source archive contains code and notebooks as well as
images; only image files were extracted, and no source code was executed.

The cited IoT-RiceMobileNet article reports model results, but the reviewed
release tree contains no exported `.tflite`, ONNX, Keras, or PyTorch model
weights. Its reported accuracy is not a PlantCare AI evaluation result.

## Sources reviewed but not adopted

- [Paddy Doctor](https://github.com/paddydoc/paddy-doctor-dataset) describes
  16,225 field images and agricultural-officer annotation. Its GitHub Apache
  license covers the repository code; the image data is distributed separately
  through Kaggle, whose applicable reuse terms were not established here. No
  image data was downloaded.
- [RiceLeafBD on Mendeley](https://data.mendeley.com/datasets/sjkptpgv79/1)
  advertises a 2,545-image, five-class CC BY 4.0 dataset, but its inspected
  record exposed no downloadable files. It is not staged.
- The [3,829-image Kaggle mirror](https://github.com/ai-agriculture-circuits-and-systems/rice_leaf_disease_classification)
  claims CC BY 4.0, but its README says the original paper is TBD and directs
  users to a Kaggle source whose original terms were not verified. It is not
  adopted for training or testing.
- [PlantVillage](https://huggingface.co/datasets/mohanty/PlantVillage) has
  54,306 controlled-condition images across 14 crop species. A Zenodo copy
  states CC BY-SA 3.0 US in its description but CC BY 4.0 in structured
  metadata; the original GitHub repository has no license declaration. The
  conflicting terms and authority are unresolved. It does not cover rice or all
  ten target crops, and its conditions are not representative of the intended
  Indonesian field test. It is not staged.
- The inspected public Hugging Face disease classifier
  [MobileNetV2 model](https://huggingface.co/linkanjarad/mobilenet_v2_1.0_224-plant-disease-identification)
  has an `other` license declaration, was trained on a different dataset, and
  does not provide the required ten-crop model. It is not adopted.

## Indonesian dataset search - 2026-12-17

The expanded search queried Kaggle's dataset catalog in English and Indonesian
for rice, maize, tomato, chili, shallot, soybean, potato, cassava, banana, and
mango, and checked Zenodo, OpenAlex, and Hugging Face dataset records. Three
Kaggle candidates self-report Indonesian image collection. None has been
downloaded or approved as a final test set.

- [Leaf Rice Disease](https://www.kaggle.com/datasets/tedisetiady/leaf-rice-disease-indonesia)
  says images were taken in Southeast Sulawesi in September 2020 against white
  paper. The listing is about 23 MB and its uploader says "feel free to use,"
  but Kaggle declares the files "Data files © Original Authors" without a
  reusable license. Treat this as a possible controlled-background training
  candidate only after obtaining explicit rights and checking its classes; it
  is not field-representative.
- [Chili Leaf Disease Image Dataset](https://www.kaggle.com/datasets/arniyusfin/chili-leaf-disease-image-dataset)
  was initially described as 2,404 raw field images from Kupang, NTT, collected
  in 2026 and verified by agricultural extension officers. In a subsequent
  response to our clarification request, the uploader said the images were
  sourced from websites, that they do not have a license or permission for the
  images, and that no extension-officer verification documentation is
  available. This conflicts with the dataset description and does not
  establish a right to reuse the images; public visibility online is not
  permission to redistribute or train on them. Kaggle declares CC BY-SA 4.0,
  but the uploader's reply does not substantiate authority to apply that
  license. **Rejected: do not download, train, evaluate, redistribute, or use
  in the APK.** The date discrepancy and the claim that images represent
  separate plants/locations remain unverified and do not change this decision.
- [Dataset Maize Leaf Disease](https://www.kaggle.com/datasets/fourthgemini/dataset-maize-leaf-disease)
  was initially described as primary maize-leaf data from Kupang, NTT, and
  declared MIT; the listing is about 26 MB. Its public file listing contains
  455 images in four folders: `BLIGHT` (209), `COMMON RUST` (86), `GRAY` (83),
  and `HEALTHY` (77). `BLIGHT` is about 46% of the files, and `GRAY` is
  undefined in the listing. In a subsequent response to our clarification
  request, the uploader said they obtained images from the internet, do not
  have an MIT license or image-use permission, and have no publication,
  collection notes, or class-source documentation. Labels have not been
  directly reviewed by an agricultural expert; the uploader referred to
  using an "agricultural-expert persona" for label review, which is not
  evidence of expert validation. Public visibility online is not permission
  to redistribute or train on the images. **Rejected: do not download, train,
  evaluate, redistribute, or use in the APK.**

Neither of these Kaggle datasets is an acceptable PlantCare AI data source
based on the uploader's clarifications. The reported collection descriptions
and Kaggle license fields are not supported by the uploader's statements.
Do not treat these candidates as Indonesian field imagery or as licensed data.
No files from these candidates have been downloaded.

### Independent publication and repository checks

Exact-title/author searches in OpenAlex, Crossref, Zenodo, Hugging Face, and
GitHub did not establish a public source repository or publication linked to
either Kaggle dataset. The Kaggle records themselves do not cite a paper or
original image source. The uploader's subsequent statements confirm the
internet-sourced origin and lack of image permissions for both candidate
datasets. Kaggle's license field is an uploader declaration; it does not
independently establish that the uploader holds the image rights.

The searches did identify separate chili research leads, not verified releases
of either Kaggle dataset:

- The 2026 IPB University paper
  [Adaptive Frame Selection Model for Yellow Leaf Disease Detection in Chili
  Plants through Field Video-Based Image Dataset Construction](https://doi.org/10.1109/icitri71999.2026.11751233)
  reports a field-video process selecting 6,566 images (3,283 healthy and
  3,283 yellow-leaf) from 97,200 frames. The paper is not openly available in
  the inspected metadata; collection location, dataset download, and dataset
  license were not established. Do not assume it is the Kaggle chili dataset.
- The Malikussaleh University paper
  [Early Detection of Chili Leaf Diseases Using Convolutional Neural Network
  Based on Leaf Images](https://doi.org/10.47709/brilliance.v6i3.8627) describes
  four classes (healthy, leaf curl, yellow leaf, and leaf spot). The article is
  CC BY-NC 4.0, but the inspected record does not provide a separate dataset
  download or license; the article license must not be assumed to license its
  underlying images.
- The Syiah Kuala University paper
  [Enhancing Chili Leaf Disease Classification Using Multimodal Visual-Thermal
  Image Fusion](https://doi.org/10.1109/icaiia70172.2026.11691946) describes
  280 paired RGB/thermal samples across four classes. Its inspected metadata
  marks the paper closed and supplies no public dataset location or dataset
  license.

These are author-contact leads only. No new dataset is approved for training,
testing, or APK distribution until its original source, image rights, labels,
and redistribution terms are established.

## Additional open-license dataset search - 2026-12-17

The search checked original dataset records and citations for global rice,
maize, tomato, and PlantVillage candidates. A license tag on a Hugging Face
repack is not treated as proof that the republisher had rights to license the
underlying photographs. No images were downloaded for this search.

- [Rice Leaf Disease Classification India](https://huggingface.co/datasets/Project-AgML/rice_leaf_disease_classification_india)
  lists 5,932 images in four classes and cites the source Mendeley record,
  [Rice Leaf Disease Image Samples](https://data.mendeley.com/datasets/fwcj7stb8r/2).
  The Hugging Face card says CC BY 4.0, but the inspected Mendeley record does
  not expose a dataset license. **Needs rights confirmation from the source
  authors; do not use yet.**
- [Dhan-Shomadhan](https://huggingface.co/datasets/Project-AgML/Dhan-Shomadhan_rice_leaf_disease_classification)
  has 1,106 rice images and a linked paper describing collection in Dhaka
  Division. Its [Mendeley source record](https://data.mendeley.com/datasets/znsxdctwtt/1)
  describes field and white-background images but exposes no license in the
  inspected record. The Hugging Face reformat says CC BY 4.0; that declaration
  alone does not establish rights for the source images. **Needs written
  permission or a source-level license; not approved.**
- [Rice Leaf Diseases Dataset](https://huggingface.co/datasets/InriaXagriscienceFM/riceleafdiseases_classification)
  lists 4,584 images, cites a separate Mendeley record, and declares CC BY 4.0
  only on the Hugging Face repack. The original Mendeley license was not
  established. **Not approved pending source-level rights verification.**
- [PlantVillage](https://huggingface.co/datasets/mohanty/PlantVillage) has
  54,306 controlled-condition images and a Hugging Face CC BY-SA 3.0
  declaration. A separate [Zenodo copy](https://zenodo.org/records/1204914)
  explicitly says CC BY-SA 3.0 US in its description, but its structured
  license metadata says CC BY 4.0, and the
  [original GitHub repository](https://github.com/spMohanty/PlantVillage-Dataset)
  has no repository license declaration. The conflicting terms and chain of
  authority need clarification. **Do not use the least restrictive tag as
  proof; not approved pending resolution with the rights holder.**
- [AgML Tomato Leaf Disease](https://huggingface.co/datasets/Project-AgML/tomato_leaf_disease)
  declares CC0 but cites a [Kaggle tomato dataset](https://www.kaggle.com/datasets/kaustubhb999/tomatoleaf)
  without establishing that its uploader held rights to dedicate all source
  images to the public domain. **Not approved.**
- [Tomato Leaf Disease Dataset](https://huggingface.co/datasets/tomatica/tomato-leaf-disease)
  declares CC BY 4.0 and claims 1,849 images from West Java. The inspected card
  does not provide a publication, original image-source records, or independent
  evidence for the collection and licensing claims. **Treat as unverified;
  request source records and rights-holder confirmation before use.**
- [A Labeled Dataset of Healthy and Diseased Maize from Tanzania](https://doi.org/10.5281/zenodo.15685236)
  is the strongest new candidate: the primary Zenodo record itself declares
  CC BY 4.0, identifies researchers affiliated with NM-AIST and TARI, and
  describes 243,539 labeled images in healthy, Maize Lethal Necrosis, and Maize
  Streak Virus classes. The archive is about 39.7 GB. The record's license is
  direct source-level evidence, but it does not independently verify every
  image's provenance or the depositors' authority over all images. **Shortlist
  for conditional maize training-data review only**; not downloaded, not
  expert-validated by PlantCare AI, and not suitable as an Indonesian test set.
  Confirm image provenance, attribution obligations, and model-distribution
  implications before training or releasing derived weights.
- [Corn Leaf Disease Classification Dataset](https://data.mendeley.com/datasets/hmkd6nbngr/1)
  describes about 17,000 images gathered partly from public repositories. Its
  inspected record exposes no license and does not document image-level
  provenance or rights. **Not approved.**

**Initial-search decision:** the Tanzania maize source is a conditional
candidate with a CC BY 4.0 declaration on its primary repository record.
Further primary-source checks and stronger candidates are recorded below. No
new dataset was downloaded, trained, evaluated, or packaged.

## Deepened primary-source rights review - 2026-12-17

This follow-up prioritized the original data deposit and its rights metadata
(Zenodo, Mendeley Data/DataCite, and Dryad/DataCite), not Kaggle or Hugging
Face mirrors. Direct CC BY or CC0 declarations are evidence of the depositor's
permission statement; they do not independently prove ownership of every
included photograph. No images were downloaded.

- **Best Indonesian lead: [Chili leaf image dataset for yellow leaf symptom
  classification](https://doi.org/10.5281/zenodo.23322122).** The primary
  Zenodo record declares CC BY 4.0 and identifies the data collector and
  research team as IPB University contributors. Its description says 6,566
  images were selected from field video: 3,283 symptomatic and 3,283 healthy,
  from five plants per group; status is described as laboratory-confirmed,
  and every image has a plant identifier. The two archives total about
  160 MB. This is the closest match to PlantCare's Indonesian field goal.
  **Conditional candidate for an initial review**, not a final benchmark:
  the effective sample is ten plants, the record does not provide the lab
  protocol/report or exact collection locality, and PlantCare has not
  independently verified the labels. Keep whole plants together when splitting
  data; do not treat its within-plant F1 as independent-plant performance.
- **Rice lead: [RiceLeaf-06-2777](https://data.mendeley.com/datasets/4sdw6gstgs/1).**
  The original Mendeley/DataCite record lists CC BY 4.0, eight university
  contributors, a location in Monirampur, Jashore, and capture dates in
  February-March 2026. It describes 2,777 JPEGs in six folders/classes:
  bacterial leaf blight, blight, brown spot, healthy, pest damage, and tungro;
  the images total about 6 GiB. **License is stated on the original dataset
  record; conditional rice-training candidate.** The inspected metadata does
  not explain the image-collection method, label protocol, or expert review;
  confirm these and inspect duplicates/splits before training. Jashore is in
  Bangladesh, so this is not an Indonesian holdout.
- **Tomato lead: [Paired tomato leaf images and field sensor data
  (Barak Valley)](https://doi.org/10.5281/zenodo.23969985).** The primary
  Zenodo/DataCite record declares CC BY 4.0. It describes 1,129 field-collected
  tomato photographs paired with sensor readings, with labels reviewed by
  plant pathologists at Assam Agricultural University: early blight (213),
  healthy (459), late blight (154), and leaf miner (303). The archive is
  728.8 MB. **Good source-level permission and label documentation for a
  conditional tomato training candidate**, but it is from India, not Indonesia;
  check image provenance, duplicate plants, and split metadata before use.
- **Soybean lead: [Auburn soybean disease image dataset (ASDID)](https://doi.org/10.5061/dryad.41ns1rnj3).**
  Dryad/DataCite lists the dataset as CC0 and identifies Auburn University
  contributors. It describes 9,981 photos gathered in Alabama in 2020-2021
  across eight healthy/disease/deficiency classes, including field-attached
  and controlled-background leaves. The deposit is about 43.4 GB. **Strong
  direct reuse permission; conditional soybean training candidate.** No
  expert label-verification protocol was found in the inspected record, and
  the file size is substantial; it is not Indonesian field evaluation data.
- **Maize severity lead: [Aerial imagery and maize southern leaf blight
  severity data](https://doi.org/10.5061/dryad.tht76hffg).** The Dryad/DataCite
  dataset record declares CC0; it describes 26,071 plot-level images collected
  over three seasons with contemporaneous field severity ratings by expert
  raters. Dataset files total 22.78 GB, including trained weights. **Strong
  direct reuse permission and credible labels for severity research**, but
  this is UAV plot imagery with a 1-9 severity target, not close-up leaf
  disease-classification data or an Indonesian holdout. The journal article
  has separate terms; follow the dataset record's CC0 for the deposited data.
- **Previously shortlisted maize: [Tanzania maize disease images](https://doi.org/10.5281/zenodo.15685236).**
  The primary Zenodo record declares CC BY 4.0 and describes 243,539 images in
  healthy, Maize Lethal Necrosis, and Maize Streak Virus classes. Its 39.7 GB
  archive is still only a conditional lead: verify image provenance and
  depositor authority, labels, and intended model-distribution obligations.

These are source records making explicit license grants, not an external audit
of rights ownership. For the strongest immediate next-step candidates, review
the Indonesian chili deposit first, then the rice and tomato records for
training data; preserve a fully independent Indonesian field holdout. Before
integrating any images or derived weights into the APK, record attribution and
license notices, confirm image provenance/label quality, and review whether
the particular distribution complies with the dataset license. This search
did not establish an equivalent direct-source image release for shallot,
potato, cassava, banana, or mango; this is not proof that none exists.

The searches did not establish Indonesian provenance for tomato, shallot,
soybean, potato, cassava, banana, or mango. Search results for potato included
datasets without verified Indonesian collection location. Zenodo results that
matched Indonesian rice disease terms were publications/PDFs rather than
downloadable image datasets, and the Hugging Face dataset query returned no
Indonesian rice-leaf result. These are bounded search results, not proof that
no other datasets exist.

## Crop identifier and remaining intake

No reusable model with both the required ten crop labels (rice, maize, tomato,
chili, shallot, soybean, potato, cassava, banana, and mango) and clearly
redistributable model weights was found in the inspected sources. Public
datasets found for individual crops are mostly disease-class datasets, not a
complete crop-identification benchmark. The crop identifier therefore remains
unavailable; dataset collection/training is still required.

The rice archive is deliberately kept outside Flutter assets and is not included
in the APK. Before any split or training:

1. Review the extracted image/label correspondence and detect duplicates.
2. Record source, license, citation, class mapping, and split provenance for
   every dataset added.
3. Keep all source images separate from the final held-out Indonesian field
   test set; do not tune thresholds against that holdout.
4. Obtain an independent Indonesian field set with expert-confirmed labels for
   the final per-class release evaluation.
5. Obtain explicit input/output tensor metadata and a licensed/exportable model
   artifact before integrating an on-device inference runtime.

Machine-readable source metadata is in `ml_data/rice/source.json`; the extracted
folder labels are in `ml_data/rice/raw/iot-rice-mobilenet/source_labels.json`.
That label file contains 773 image records across six source classes, derived
from the archive's folder names. These are source labels only: PlantCare AI has
not independently reviewed them, and they must not be used as the final
Indonesian test set.
