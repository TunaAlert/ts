local ddoc_lib = require("/programs/api/ddoc")


---@class ddoc.Page.Span
---@field text string -- the text
---@field column integer -- the column if the first character
---@field row integer -- the row

---@class ddoc.Page.Part
---@field color ccTweaked.colors.color -- the color of the part
---@field spans ddoc.Page.Span[] -- the spans of the part

---@class ddoc.Page.Footer
---@field lines integer
---@field parts ddoc.Page.Part[]

---@class ddoc.Page
---@field parts ddoc.Page.Part[] -- The parts of the page
---@field pagenumber integer
---@field chapternumber integer
---@field chaptertitle string


--- Extracts the underlying non-contentwrapper elements making up the document
---@param ddoc ddoc|string -- the ddoc to turn to basics
---@return table -- a table of commands
local function extract_low_level(ddoc)
    local cmd = {}
    if type(ddoc) == "string" then
       cmd[#cmd+1] = {"write", ddoc}
    elseif ddoc.what == "text" then
        ---@cast ddoc ddoc.Text
        cmd[#cmd+1] = {"set", "color", ddoc.color}
        cmd[#cmd+1] = {"set", "align", ddoc.align}
        cmd[#cmd+1] = {"write", ddoc.text}
    elseif ddoc.what == "pagenumber" then
        ---@cast ddoc ddoc.Pagenumber
        cmd[#cmd+1] = {"set", "color", ddoc.color}
        cmd[#cmd+1] = {"set", "align", ddoc.align}
        cmd[#cmd+1] = {"pagenumber"}
    elseif ddoc.what == "chapternumber" then
        ---@cast ddoc ddoc.Chapternumber
        cmd[#cmd+1] = {"set", "color", ddoc.color}
        cmd[#cmd+1] = {"set", "align", ddoc.align}
        cmd[#cmd+1] = {"chapternumber"}
    elseif ddoc.what == "chaptertitle" then
        ---@cast ddoc ddoc.Chaptertitle
        cmd[#cmd+1] = {"set", "color", ddoc.color}
        cmd[#cmd+1] = {"set", "align", ddoc.align}
        cmd[#cmd+1] = {"chaptertitle"}
    elseif ddoc.what == "linebreak" then
        ---@cast ddoc ddoc.Break.Line
        cmd[#cmd+1] = {"linebreak"}
    elseif ddoc.what == "pagebreak" then
        ---@cast ddoc ddoc.Break.Page
        cmd[#cmd+1] = {"pagebreak"}
    elseif (ddoc.what == "span") or (ddoc.what == "paragraph") or (ddoc.what == "chapter") or (ddoc.what == "document") then
        ---@cast ddoc ddoc.ContentWrapper
        if ddoc.what == "chapter" then
            ---@cast ddoc ddoc.Chapter
            cmd[#cmd+1] = {"set", "chaptertitle", ddoc.title}
        end
        for _, subdoc in ipairs(ddoc.content) do
            local appended = extract_low_level(subdoc)
            table.move(appended, 1, #appended, #cmd + 1, cmd)
        end
    end
    return cmd
end

--- Writes text until the next command would break into the next page
---@param commands table[]
---@param columns integer
---@param rows integer
---@param pagenumber integer
---@param chapternumber integer
---@param chaptertitle? string
---@return ddoc.Page.Part[], integer executed_commands, table? prefix
local function run_commands(commands, columns, rows, pagenumber, chapternumber, chaptertitle)
    local color_parts = {}
    local cmd = 1
    local broke_page = false
    local prefix = nil

    local color = colors.black
    local alignment = ddoc_lib.Alignment.start

    local r, c = 1, 1

    while cmd <= #commands and not broke_page do
        local current = commands[cmd]
        local literal = ""

        if current[1] == "chapternumber" then
            literal = tostring(chapternumber)
        elseif current[1] == "chaptertitle" then
            literal = chaptertitle or ""
        elseif current[1] == "linebreak" then
            r = r+1
            c = 1
            broke_page = r > rows
            cmd = cmd + 1
        elseif current[1] == "pagebreak" then
            broke_page = true
            cmd = cmd + 1
        elseif current[1] == "pagenumber" then
            literal = tostring(pagenumber)
        elseif current[1] == "set" then
            if current[2] == "align" then
                alignment = current[3]
            elseif current[2] == "color" then
                color = current[3]
            end
            cmd = cmd + 1
        elseif current[1] == "write" then
            literal = current[2] or ""
        end

        if #literal > 0 then
            ---@type ddoc.Page.Span[]
            local part = color_parts[color]
            if not part then
                part = {}
            end

            local written = 0

            for word, whitespace in string.gmatch(literal, "([^%s]+)(%s*)") do
                if c + #word - 1 > columns then
                    r = r + 1
                    c = 1
                    if r > rows then
                        broke_page = true
                    end
                end
                if not broke_page then
                    if alignment == "start" then
                        part[#part+1] = {
                            text = word,
                            row = r,
                            column = c
                        }
                        c = c + #word + #whitespace
                        written = written + 1
                    elseif alignment == "left" then
                        if c == 1 or written > 0 then
                            part[#part+1] = {
                                text = word,
                                row = r,
                                column = c
                            }
                            c = c + #word + #whitespace
                            written = written + 1
                        else
                            c = 1
                            r = r + 1
                            if r > rows then
                                broke_page = true
                            else
                                part[#part+1] = {
                                    text = word,
                                    row = r,
                                    column = c
                                }
                                c = c + #word + #whitespace
                                written = written + 1
                            end
                        end
                    elseif alignment == "center" then
                        local new_c = math.floor((columns-#word)/2)+1
                        if c > new_c then
                            c = 1
                            r = r + 1
                        end
                        if r > rows then
                            broke_page = true
                        else
                            part[#part+1] = {
                                text = word,
                                row = r,
                                column = new_c
                            }
                            c = new_c + #word + #whitespace
                            written = written + 1
                        end
                    elseif alignment == "right" then
                        local new_c = columns-#word+1
                        if c > new_c then
                            c = 1
                            r = r + 1
                        end
                        if r > rows then
                            broke_page = true
                        else
                            part[#part+1] = {
                                text = word,
                                row = r,
                                column = new_c
                            }
                            c = new_c + #word + #whitespace
                            written = written + 1
                        end
                    end
                    
                    if c > columns then
                        r = r + 1
                        c = 1
                        if r > rows then
                            broke_page = true
                        end
                    end
                end
                if broke_page then
                    if written > 0 then
                        if prefix == nil then
                            prefix = {"write", word .. whitespace}
                        else
                            prefix[2] = prefix[2] .. word .. whitespace
                        end
                    end
                end
            end
            
            if written > 0 then
                cmd = cmd + 1
            end
            color_parts[color] = part
        end
    end

    ---@type ddoc.Page.Part[]
    local parts = {}

    for color, spans in pairs(color_parts) do
        parts[#parts+1] = {
            color = color,
            spans = spans
        }
    end

    return parts, cmd-1, prefix
end

--- Creates the footer for the given page number
---@param footer ddoc.Footer|nil
---@param columns integer
---@param rows integer
---@param page_number integer
---@param chapter_number integer
---@param chapter_title? string
---@return ddoc.Page.Footer
local function parse_footer(footer, columns, rows, page_number, chapter_number, chapter_title)
    if footer == nil then
        return {
            lines = 0,
            parts = {}
        }
    end

    local cmds = extract_low_level(footer)
    local parts, executed, prefix = run_commands(cmds, columns, rows, page_number, chapter_number, chapter_title)

    local lines = 0
    for _, part in ipairs(parts) do
        for _, span in part.spans do
            lines = math.max(lines, span.row)
        end
    end

    for _, part in ipairs(parts) do
        for _, span in part.spans do
            span.row = rows - lines + span.row
        end
    end

    return {
        lines = lines,
        parts = parts
    }
end

--- Packages the ddoc into a sequence of pages of the given size.
---@param document ddoc -- the document to be turned to pages
---@param columns integer -- the width of the page in characters
---@param rows integer -- the height of the page in characters
---@return ddoc.Page[] pages
local function as_pages(document, columns, rows)
    local document_footer = nil
    local chapter_number = 0
    local chapter_title = ""
    if document.what == "document" then
        ---@cast document ddoc.Document
        document_footer = document.footer
    end
    local low_level_commands = extract_low_level(document)

    ---@type ddoc.Page[]
    local pages = {}

    local command_index = 1
    while command_index <= #low_level_commands do
        local next_command = low_level_commands[command_index]
        if not next_command then
            return pages
        end

        if next_command[1] == "set" then
            if next_command[2] == "chaptertitle" then
                chapter_title = next_command[3]
                chapter_number = chapter_number + 1
            end
        end

        local page_footer = parse_footer(document_footer, columns, rows, #pages, chapter_number, chapter_title)
        
        local follow_commands = {table.unpack(low_level_commands, command_index)}

        local parts, executed, prefix = run_commands(follow_commands, columns, rows - page_footer.lines, #pages+1, chapter_number, chapter_title)

        table.move(page_footer.parts, 1, #page_footer.parts, #parts + 1, parts)
        ---@type ddoc.Page
        local page_draft = {
            parts = parts,
            chapternumber = chapter_number,
            chaptertitle = chapter_title,
            pagenumber = #pages + 1
        }
        
        command_index = command_index + executed
        if prefix then
            table.insert(low_level_commands, command_index - 1, prefix)
        end
        local colored_parts = {}
        ---@type ddoc.Page
        local page = {
            parts = {},
            chapternumber = chapter_number,
            chaptertitle = chapter_title,
            pagenumber = #pages + 1
        }
        for _, part in ipairs(page_draft.parts) do
            ---@type ddoc.Page.Part
            local p = colored_parts[part.color]
            if p == nil then
                p = {
                    color = part.color,
                    spans = {}
                }
            end
            table.move(part.spans, 1, #part.spans, #p.spans + 1, p.spans)
            colored_parts[part.color] = p
        end
        for _, part in pairs(colored_parts) do
            page.parts[#page.parts+1] = part
        end
        pages[#pages+1] = page
    end

    return pages
end

return {
    as_pages = as_pages
}