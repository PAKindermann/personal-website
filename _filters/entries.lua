-- Builds the entry lists in index.qmd from publications.yml.

local DATA_FILE = "publications.yml"
local data = nil

local function project_dir()
  if quarto and quarto.project and quarto.project.directory then
    return quarto.project.directory
  end
  local input = PANDOC_STATE and PANDOC_STATE.input_files and PANDOC_STATE.input_files[1]
  if input and input ~= "-" then
    return pandoc.path.directory(input)
  end
  return "."
end

local function data_path()
  return pandoc.path.join({ project_dir(), DATA_FILE })
end

-- links to local files are skipped if the file is missing
local function is_local(target)
  return not target:match("^%a[%w+.-]*:") and not target:match("^#")
end

local function local_file_exists(target)
  local path = target:gsub("[?#].*$", ""):gsub("^/", "")
  local fh = io.open(pandoc.path.join({ project_dir(), path }), "rb")
  if fh then fh:close() return true end
  return false
end

local function load_data()
  if data then return data end
  local path = data_path()
  local fh = io.open(path, "r")
  if not fh then
    io.stderr:write("[entries.lua] Could not open " .. path .. "\n")
    data = {}
    return data
  end
  local content = fh:read("a")
  fh:close()
  data = pandoc.read("---\n" .. content .. "\n---\n", "markdown").meta
  return data
end

local stringify = pandoc.utils.stringify

local function is_empty(value)
  return value == nil or stringify(value):match("^%s*$") ~= nil
end

local function to_inlines(value)
  local kind = pandoc.utils.type(value)
  if kind == "Inlines" then return value end
  if kind == "Blocks" then return pandoc.utils.blocks_to_inlines(value) end
  return pandoc.Inlines({ pandoc.Str(stringify(value)) })
end

local function to_blocks(value)
  local kind = pandoc.utils.type(value)
  if kind == "Blocks" then return value end
  return pandoc.Blocks({ pandoc.Para(to_inlines(value)) })
end

local function slugify(text)
  local slug = text:lower():gsub("[^%w]+", "-"):gsub("^-+", ""):gsub("-+$", "")
  return slug:sub(1, 48):gsub("-+$", "")
end

local function line(class, inlines)
  return pandoc.Div({ pandoc.Plain(inlines) }, pandoc.Attr("", { class }))
end

local function render_entry(entry)
  local id = not is_empty(entry.id) and stringify(entry.id) or slugify(stringify(entry.title))
  local abstract_id = "abstract-" .. id
  local blocks = pandoc.Blocks({})

  local title = to_inlines(entry.title)
  if not is_empty(entry.url) then
    title = pandoc.Inlines({ pandoc.Link(title, stringify(entry.url)) })
  end
  blocks:insert(line("entry-title", title))

  if not is_empty(entry.authors) then
    blocks:insert(line("entry-authors", to_inlines(entry.authors)))
  end

  local venue = pandoc.Inlines({})
  if not is_empty(entry.venue) then venue:extend(to_inlines(entry.venue)) end
  if not is_empty(entry.year) then
    if #venue > 0 then venue:extend({ pandoc.Str(","), pandoc.Space() }) end
    venue:insert(pandoc.Str(stringify(entry.year)))
  end
  if #venue > 0 then blocks:insert(line("entry-venue", venue)) end

  if not is_empty(entry.note) then
    blocks:insert(line("entry-note", to_inlines(entry.note)))
  end

  local has_abstract = not is_empty(entry.abstract)
  local actions = pandoc.Inlines({})
  if has_abstract then
    actions:insert(pandoc.RawInline("html",
      '<button type="button" class="abstract-toggle" aria-expanded="false" aria-controls="'
      .. abstract_id .. '">Abstract</button>'))
  end
  if not is_empty(entry.links) then
    for _, el in ipairs(to_inlines(entry.links)) do
      if el.t == "Link" then
        if is_local(el.target) and not local_file_exists(el.target) then
          io.stderr:write("[entries.lua] Link left out, file not found: " .. el.target .. "\n")
        else
          el.classes:insert("entry-link")
          if #actions > 0 then actions:insert(pandoc.Space()) end
          actions:insert(el)
        end
      end
    end
  end
  if #actions > 0 then blocks:insert(line("entry-actions", actions)) end

  if has_abstract then
    local abstract = pandoc.Blocks({})
    abstract:extend(to_blocks(entry.abstract))
    if not is_empty(entry.keywords) then
      local kw = pandoc.Inlines({ pandoc.Str("Keywords:"), pandoc.Space() })
      kw:extend(to_inlines(entry.keywords))
      abstract:insert(pandoc.Para({ pandoc.Emph(kw) }))
    end
    blocks:insert(pandoc.Div(abstract, pandoc.Attr(abstract_id, { "abstract" })))
  end

  return pandoc.Div(blocks, pandoc.Attr(id, { "entry" }))
end

function Div(el)
  if not el.classes:includes("entries") then return nil end
  local key = el.attributes["source"]
  local list = key and load_data()[key]
  if not list then
    io.stderr:write("[entries.lua] No list called '" .. tostring(key) .. "' in " .. DATA_FILE .. "\n")
    return {}
  end
  local out = pandoc.Blocks({})
  for _, entry in ipairs(list) do
    out:insert(render_entry(entry))
  end
  return pandoc.Div(out, pandoc.Attr("", { "entries" }))
end

function Span(el)
  if el.classes:includes("current-year") then
    return pandoc.Str(os.date("%Y"))
  end
end
