library("shiny")
library("move2")

## ---- helpers --------------------------------------------------------------

# maximum number of track IDs listed on screen (the total is always shown)
maxListed <- 50

# an attribute can define tracks if it is text, a factor or an integer (no units)
isUsableTrackId <- function(x) {
  (is.character(x) || is.factor(x) || is.integer(x) || inherits(x, "integer64")) &&
    !inherits(x, "units")
}

usableColumns <- function(df) {
  names(df)[vapply(names(df), function(n) isUsableTrackId(df[[n]]), logical(1))]
}

# attributes offered in the dropdown, grouped by where they are stored
attributeChoices <- function(data) {
  trk <- sort(usableColumns(mt_track_data(data)))
  evt <- sort(setdiff(usableColumns(data), trk))
  choices <- list("")
  if (length(trk) > 0) choices[["Track attributes"]] <- as.list(trk)
  if (length(evt) > 0) choices[["Location attributes"]] <- as.list(evt)
  choices
}

# values of an attribute per location (track attributes are repeated for each location)
attributeValues <- function(data, attr) {
  if (attr %in% names(mt_track_data(data))) {
    trk <- mt_track_data(data)
    trk[[attr]][match(mt_track_id(data), trk[[mt_track_id_column(data)]])]
  } else {
    data[[attr]]
  }
}

# unique IDs as text, sorted: numerically if all IDs are whole numbers, otherwise alphabetically
sortIds <- function(ids) {
  ids <- unique(as.character(ids))
  if (length(ids) > 0 && all(grepl("^-?[0-9]+$", ids))) ids[order(as.numeric(ids))] else sort(ids)
}

# text listing IDs, one per line, sorted and shortened when there are many
listIds <- function(ids) {
  ids <- sortIds(ids)
  shown <- head(ids, maxListed)
  more <- if (length(ids) > maxListed) paste0("\n... and ", length(ids) - maxListed, " more") else ""
  paste0(paste(shown, collapse = "\n"), more)
}

# The new track ID of every location: the values of the selected attribute.
# Also counts unused factor levels (e.g. all ring IDs of the whole Movebank study),
# which are removed when the attribute is applied.
planTrackIds <- function(data, attr) {
  values <- attributeValues(data, attr)
  if (is.null(values)) {
    stop('"', attr, '" is not an attribute of the data.', call. = FALSE)
  }
  unusedLevels <- if (is.factor(values)) nlevels(values) - length(unique(values[!is.na(values)])) else 0
  list(values = values, ids = as.character(values), unusedLevels = unusedLevels)
}

# new tracks that contain locations of more than one individual, as a named list
# (track ID -> individuals); empty if none, or if the data have no individual_local_identifier
mixedTracks <- function(data, newIds) {
  animalCol <- "individual_local_identifier"
  if (!(animalCol %in% names(data) || animalCol %in% names(mt_track_data(data)))) return(list())
  animals <- as.character(attributeValues(data, animalCol))
  perTrack <- lapply(split(animals, newIds), function(a) sortIds(a[!is.na(a)]))
  perTrack <- perTrack[sortIds(names(perTrack))]
  Filter(function(a) length(a) > 1, perTrack)
}

# one row per new track: number of locations and the current tracks it contains
changeTable <- function(data, newIds) {
  oldIds <- as.character(mt_track_id(data))
  groups <- split(seq_along(newIds), factor(newIds, levels = sortIds(newIds)))
  nOld <- length(unique(oldIds))
  shorten <- function(x) {
    x <- sortIds(x)
    if (nOld > 1 && length(x) == nOld) return(paste0("all ", nOld, " current tracks"))
    if (length(x) > 5) paste0(paste(head(x, 5), collapse = ", "), ", ... (", length(x), " in total)") else paste(x, collapse = ", ")
  }
  tbl <- data.frame(
    "New track ID" = names(groups),
    "Locations" = vapply(groups, length, integer(1)),
    "Current track(s) included" = vapply(groups, function(i) shorten(oldIds[i]), character(1)),
    check.names = FALSE
  )
  rownames(tbl) <- NULL
  tbl
}

# sentence describing how the current tracks relate to the new tracks
describeChange <- function(data, newIds) {
  oldIds <- as.character(mt_track_id(data))
  nOld <- length(unique(oldIds))
  nNew <- length(unique(newIds))
  oldWhole <- all(tapply(newIds, oldIds, function(x) length(unique(x))) == 1)  # each current track stays in one piece
  newSingle <- all(tapply(oldIds, newIds, function(x) length(unique(x))) == 1) # each new track comes from one current track
  if (oldWhole && newSingle) {
    paste0("The ", nOld, " track(s) keep the same locations; only their IDs changed.")
  } else if (oldWhole) {
    paste0("The ", nOld, " current track(s) were joined into ", nNew, " new track(s).")
  } else if (newSingle) {
    paste0("The ", nOld, " current track(s) were split into ", nNew, " new track(s).")
  } else {
    paste0("The locations of the ", nOld, " current track(s) were regrouped into ", nNew,
           " new track(s); new tracks contain parts of several current tracks.")
  }
}

# define the tracks by `attr` as planned by planTrackIds(); returns the new data,
# or stops with a clear message
setTrackId <- function(data, attr, plan) {
  if (!isUsableTrackId(plan$values)) {
    stop('"', attr, '" cannot be used to define tracks. The attribute needs to be text or a whole number (without units).', call. = FALSE)
  }
  nMissing <- sum(is.na(plan$values))
  if (nMissing > 0) {
    stop('"', attr, '" has no value in ', nMissing, " location(s). Every location needs a value to define its track.", call. = FALSE)
  }
  # remove unused factor levels, so following Apps only see the tracks that exist
  if (plan$unusedLevels > 0) {
    if (attr %in% names(mt_track_data(data))) {
      trk <- mt_track_data(data)
      trk[[attr]] <- droplevels(trk[[attr]])
      data <- mt_set_track_data(data, trk)
    } else {
      data[[attr]] <- droplevels(data[[attr]])
    }
  }
  res <- mt_set_track_id(data, attr)
  # locations must be grouped by track and ordered by time within each track
  if (!mt_is_track_id_cleaved(res) || !mt_is_time_ordered(res, non_zero = FALSE)) {
    res <- res[order(mt_track_id(res), mt_time(res)), ]
  }
  res
}

## ---- UI -------------------------------------------------------------------

shinyModuleUserInterface <- function(id, label) {
  ns <- NS(id)
  tagList(
    titlePanel("Define Track IDs"),
    sidebarLayout(
      sidebarPanel(
        width = 3,
        h4("Track ID"),
        uiOutput(ns("uiAttributeLnew")),
        helpText("Attributes with units, timestamps, decimal numbers and TRUE/FALSE values are not shown, as they cannot define tracks."),
        helpText(strong("Make sure each new track contains only one animal."), "Tracks of several animals cause errors or misleading results in following Apps."),
        actionButton(ns("gobttn"), "Apply selected attribute", class = "btn-primary btn-block"),
        uiOutput(ns("message"))
      ),
      mainPanel(
        width = 9,
        uiOutput(ns("summary")),
        # preview of current and selected IDs; hidden while the Result shows the selected attribute
        uiOutput(ns("preview"))
      )
    )
  )
}

## ---- server ---------------------------------------------------------------

# The parameter "data" is reserved for the data object passed on from the previous app
shinyModule <- function(input, output, session, data) {
  ns <- session$ns

  # the button is not a setting; restoring its click count would re-run Apply at start
  setBookmarkExclude("gobttn")

  currentCol <- mt_track_id_column(data)
  currentIds <- unique(mt_track_id(data))

  output$uiAttributeLnew <- renderUI({
    # selectInput() keeps a stored ("Store settings") value when the App is restored
    selectInput(ns("attributeLnew"), "Select attribute that will define the track ID",
                choices = attributeChoices(data), selected = "")
  })

  output$preview <- renderUI({
    sel <- input$attributeLnew
    shown <- applied()$attr
    if (!is.null(shown) && shown != "" && identical(sel, shown)) return(NULL)
    tagList(
      if (!is.null(shown)) hr(),
      fluidRow(
        column(6, h4(textOutput(ns("currTitle"))), verbatimTextOutput(ns("currID"))),
        column(6, h4(textOutput(ns("newTitle"))), verbatimTextOutput(ns("selecID")))
      )
    )
  })

  output$currTitle <- renderText(paste0("Current: '", currentCol, "' (n = ", length(currentIds), ")"))
  output$currID <- renderText(listIds(currentIds))

  # new track IDs that the selected attribute would create
  selectedPlan <- reactive({
    attr <- input$attributeLnew
    if (is.null(attr) || attr == "") return(NULL)
    tryCatch(planTrackIds(data, attr), error = function(e) NULL)
  })

  output$newTitle <- renderText({
    plan <- selectedPlan()
    if (is.null(plan)) return("Selected: none")
    paste0("Selected: '", input$attributeLnew, "' (n = ", length(unique(plan$ids)), ")")
  })
  output$selecID <- renderText({
    plan <- selectedPlan()
    if (is.null(plan)) return("")
    listIds(plan$ids)
  })

  # The data change only when Apply is clicked. A stored attribute ("Store settings")
  # is applied automatically when the App starts with stored settings.
  applied <- reactiveVal(list(attr = NULL, how = NULL))
  observeEvent(input$gobttn, {
    applied(list(attr = input$attributeLnew, how = "button"))
  }, ignoreInit = TRUE)
  onRestore(function(state) {
    stored <- state$input[["attributeLnew"]]
    if (is.null(stored)) stored <- state$input[[ns("attributeLnew")]]
    if (!is.null(stored) && stored != "") {
      applied(list(attr = stored, how = "stored"))
    }
  })

  result <- reactive({
    attr <- applied()$attr
    if (is.null(attr)) {
      return(list(data = data, status = NULL))
    }
    if (attr == "") {
      return(list(data = data, status = "empty"))
    }
    if (attr == currentCol) {
      return(list(data = data, status = "same"))
    }
    tryCatch({
      plan <- planTrackIds(data, attr)
      res <- setTrackId(data, attr, plan)
      logger.info(paste0("The track ID is now defined by '", attr, "' (", length(unique(mt_track_id(res))), " tracks)."))
      if (plan$unusedLevels > 0) {
        logger.info(paste0("Removed ", plan$unusedLevels, " unused value(s) from the possible values of '", attr, "'."))
      }
      mixed <- mixedTracks(data, plan$ids)
      if (length(mixed) > 0) {
        logger.warn(paste0("Track(s) with more than one individual: ", paste(names(mixed), collapse = ", ")))
      }
      list(data = res, status = "ok", plan = plan, mixed = mixed)
    }, error = function(e) {
      msg <- paste(conditionMessage(e), "The data are passed on unchanged.")
      logger.info(msg)
      list(data = data, status = "error", message = msg)
    })
  })

  output$message <- renderUI({
    if (!identical(result()$status, "error")) return(NULL)
    p(style = "color: red; margin-top: 0.5em;", result()$message)
  })

  # result box: what happened at the last Apply
  output$summary <- renderUI({
    res <- result()
    if (is.null(res$status)) return(NULL)
    attr <- applied()$attr
    how <- if (identical(applied()$how, "stored")) " (applied from the stored settings)" else ""
    text <- switch(res$status,
      empty = "No attribute was selected. The tracks are unchanged and the data are passed on unchanged.",
      same = paste0("'", attr, "' already defines the tracks. Nothing was changed."),
      error = paste0("'", attr, "' could not be applied. ", res$message),
      ok = paste0("The tracks are now defined by '", attr, "'", how, ". ", describeChange(data, res$plan$ids),
                  " This data is passed on to the next App."))
    colour <- if (res$status == "ok") "#dff0d8" else if (res$status == "error") "#f2dede" else "#f5f5f5"
    tbl <- summaryTable()
    mixed <- if (identical(res$status, "ok")) res$mixed else list()
    warning <- if (length(mixed) > 0) {
      shown <- head(names(mixed), 5)
      details <- paste0("'", shown, "' (", vapply(mixed[shown], function(a) paste(a, collapse = ", "), character(1)), ")", collapse = "; ")
      paste0("Warning: different individuals were combined into the same track: ", details,
             if (length(mixed) > 5) paste0("; and ", length(mixed) - 5, " more track(s)") else "",
             ". Each track must contain only one individual. Tracks with several individuals will cause errors in following Apps, ",
             "or will produce misleading results. Please choose another attribute.")
    }
    tagList(
      h4("Result"),
      div(style = paste0("background:", colour, "; padding: 10px; border-radius: 4px;"), text),
      if (!is.null(warning)) p(style = "color: red; font-weight: bold; margin-top: 0.5em;", warning),
      if (identical(res$status, "ok") && res$plan$unusedLevels > 0) {
        p(style = "color: #555; margin-top: 0.5em;",
          paste0("Note: besides the ", length(unique(res$plan$ids)), " value(s) in your data, '", attr, "' listed ",
                 res$plan$unusedLevels, " more possible value(s) that do not occur in the data (e.g. from the whole Movebank study). ",
                 "These unused values were removed, so following Apps only see the ", length(unique(res$plan$ids)), " track(s) that exist."))
      },
      if (!is.null(tbl)) {
        tagList(
          tableOutput(ns("summaryTable")),
          if (nrow(tbl) > maxListed) p(paste0("Showing the first ", maxListed, " of ", nrow(tbl), " new tracks."))
        )
      }
    )
  })

  summaryTable <- reactive({
    if (!identical(result()$status, "ok")) return(NULL)
    changeTable(data, result()$plan$ids)
  })
  output$summaryTable <- renderTable(head(summaryTable(), maxListed), striped = TRUE, digits = 0)

  # data must be returned. Either the unmodified input data, or the modified data by the app
  return(reactive(result()$data))
}
