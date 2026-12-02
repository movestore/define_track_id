# Define Track IDs

MoveApps

Github repository: github.com/movestore/define_track_id

## Description
Join or split tracks by choosing an attribute of the data that defines which locations belong to the same track.

## Documentation
Every location of a dataset belongs to a track. If the data were downloaded from Movebank with the Movebank App, by default each track corresponds to a deployment, i.e. the period one tag was attached to one animal. One animal can have several deployments, and often it makes sense to keep them as separate tracks, as there might be large gaps between them.

With this App you choose an attribute of the data, and all locations with the same value of this attribute form one track. This way you can:

1. **join** several tracks into one, e.g. all deployments of the same animal by choosing the animal name (keep in mind the possible gaps between deployments);
2. **split** tracks into several tracks, e.g. by an attribute that assigns a season or a behavioural state to each location (also one created by another App). This can create a very large number of tracks.

Before applying, the App lists the current tracks and the tracks the selected attribute would create. After applying, a result box explains what happened: whether the tracks were joined, split or regrouped, and how many new tracks there are. A table shows for each new track its number of locations and which of the current tracks it contains.

Each track must contain the locations of only one animal. If the data contain the animal names, the App shows a warning when a new track combines several animals.

### Application scope
#### Generality of App usability
This App was developed for any taxonomic group.

#### Required data properties
The App works with any location data. The attribute used to define the tracks must have a value in every location. The warning about tracks that combine several animals is only shown if the data contain the attribute `individual_local_identifier` (the animal ID of Movebank).

### Input type
`move2::move2_loc`

### Output type
`move2::move2_loc`

### Artefacts
none

### Settings
`Select attribute that will define the track ID`: all track and location attributes that can define tracks, i.e. text or whole numbers without units, grouped into "Track attributes" and "Location attributes". Attributes with units, timestamps, decimal numbers and TRUE/FALSE values are not listed. It is possible to type in the field to search. Default: empty (the tracks remain unchanged).

`Apply selected attribute`: click to redefine the tracks with the selected attribute. The data only change when this button is clicked. If the settings have been stored, the stored attribute is applied automatically in future Workflow runs.

### Changes in output data
The tracks are redefined by the selected attribute, which becomes the track ID of the data:

- If a track attribute is selected, it is also added to every location. The attribute that defined the tracks before is kept as a location attribute.
- When tracks are joined, the track information (e.g. tag, deployment, animal attributes) of all joined tracks is combined; attributes that differ between the joined tracks then contain several values for the new track.
- If the selected attribute has a list of possible values that do not occur in the data (e.g. all ring IDs of the whole Movebank study), these unused values are removed, so following Apps only see the tracks that exist. This is reported in the result box.
- If needed, the locations are sorted by track and time.

No locations are removed and no values of the locations are changed. If no attribute is applied, or the selected attribute already defines the tracks, the data remain unchanged.

### Errors and null handling
**Missing values:** if the selected attribute has no value in some locations, it cannot define the tracks. A red message is shown and the input data are passed on unchanged.

**Stored attribute not in the data:** if the stored attribute does not exist in the data of a later Workflow run, a red message is shown and the input data are passed on unchanged.

**Several animals in one track (most common error):** if the selected attribute combines locations of different animals into one track (e.g. choosing `sex` when there are several females), this will cause errors in following Apps, or will produce misleading results. If the data contain `individual_local_identifier`, a red warning names the affected tracks and animals. The data are still passed on; choose another attribute. Without `individual_local_identifier` the App cannot detect this; check the column "Current track(s) included" of the result table.

**Very many tracks:** splitting by an attribute with many different values creates many tracks, which can make following Apps slow. The lists on screen show the first 50 track IDs and the total number.

### Technical details
- The track ID is set with `move2::mt_set_track_id()`. Attributes of class character, factor, integer or integer64 without units can be used.
- Values of track attributes are assigned to each location through the current track ID.
- Unused factor levels of the new track ID are dropped (`droplevels()`), in the location data and the track data.
- If the locations are not grouped by track or not ordered by time after setting the new track ID, they are ordered by track and timestamp, so the output is a valid `move2` object.
- Tracks combining several animals are detected by counting the different values of `individual_local_identifier` within each new track.
- When the App starts with stored settings, the stored attribute is applied without clicking the button; the click count of the button is not stored.
