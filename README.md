# Define Track IDs

MoveApps

Github repository: *github.com/movestore/define_track_id*

## Description
Tracks can be joined or split by choosing any suitable attribute present in the dataset to define the track ID.

## Documentation
The track ID defines which locations belong to the same track. If the data were downloaded from Movebank with the Movebank App, by default each track corresponds to a deployment. One animal can have several deployments, and mostly it makes sense to keep them as separate tracks, as there might be large gaps between these deployments. With this App you can:

(1) **join** several tracks into one, e.g. by choosing `individual_local_identifier`, which joins all tracks of the same individual into one (keep in mind the possible gaps). Make sure you always join tracks in a way that the data within a track correspond to only one individual.

(2) **split** one track into several tracks by using an attribute (also one created in another App) which assigns to each location e.g. a season or a behavioural state (be aware that this can create a very large number of tracks).

The App shows the attribute currently defining the tracks with its track IDs, and for the selected attribute the track IDs that will be created. Long lists are shortened to the first 50 IDs; the total number is always shown.

### Application scope
#### Generality of App usability
This App was developed for any taxonomic group.

#### Required data properties
The App should work for any kind of (location) data. The attribute used to define the tracks must have a value in every location.

### Input type
`move2::move2_loc`

### Output type
`move2::move2_loc`

### Artefacts
none

### Settings
`Select attribute that will define the track ID` (attributeLnew): all track and location attributes that can define tracks (text or whole numbers without units), grouped into "Track attributes" and "Location attributes". It is possible to type in the field to search. Default: empty (the tracks remain unchanged).

`Apply selected attribute` (gobttn): click to redefine the tracks with the selected attribute. The data only change when this button is clicked. When the settings have been stored ("Store settings"), the stored attribute is applied automatically in future Workflow runs.

After applying, a **Result** box shows what happened: whether the current tracks were joined, split or regrouped, how many new tracks were created, and that this data is passed on to the next App. A table lists each new track with its number of locations, the current track(s) it contains and, if the data contain `individual_local_identifier`, the number of animals in it. A warning is shown if a new track contains locations of more than one animal.

### Changes in output data
The track ID of the data is redefined by the selected attribute. If a track attribute is selected, it is also added to the location data. If the new tracks are not grouped or not ordered by time, the locations are sorted by track and timestamp, as required by `move2`. No locations are removed or changed.

If no attribute is selected, the input data remains unchanged.

### Errors and null handling
**Setting `Select attribute that will define the track ID`:** if the selected attribute has no value in some locations, a red message is shown and the input data are passed on unchanged. Only attributes that can define tracks are offered; timestamps, logical values, decimal numbers and attributes with units (e.g. weight, battery voltage) are not listed.

**Common error:** if the selected attribute joins locations of several individuals into one track, following Apps will fail or produce misleading results.

### Technical details
- The track ID is set with `move2::mt_set_track_id()`.
- After setting the track ID, the locations are ordered by track and timestamp if needed, so the output is a valid `move2` object for subsequent Apps.
