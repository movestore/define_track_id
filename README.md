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
The App works with any location data. The attribute used to define the tracks must have a value in every location.

### Input type
`move2::move2_loc`

### Output type
`move2::move2_loc`

### Artefacts
none

### Settings
`Select attribute that will define the track ID`: all track and location attributes that can define tracks, i.e. text or whole numbers without units, grouped into "Track attributes" and "Location attributes". Attributes with units, timestamps, decimal numbers and TRUE/FALSE values are not listed.

`Apply selected attribute`: click to redefine the tracks with the selected attribute. The data only change when this button is clicked.

### Changes in output data
The selected attribute becomes the track ID. When tracks are joined, their track information is combined. No locations are removed or changed. If no attribute is applied, the data remain unchanged.

### Errors and null handling
**Missing values:** if the selected attribute has no value in some locations, a red message is shown and the data are passed on unchanged.

**Several animals in one track:** this will cause errors in following Apps, or will produce misleading results. If the data contain `individual_local_identifier`, a red warning names the affected tracks; otherwise check the result table.

### Technical details
- The track ID is set with `move2::mt_set_track_id()`.
- Unused factor levels of the new track ID are dropped.
- If needed, locations are ordered by track and time.
