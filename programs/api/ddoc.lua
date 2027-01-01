---@class ddoc
---@field what string

---@enum ddoc.Alignment
local Alignment = {
    start = "start",
    left = "left",
    center = "center",
    right = "right"
}

---@enum ddoc.Color
local Color = {
    contrast = "contrast",
    background = "background",
    white = "white",
    orange = "orange",
    magenta = "magenta",
    lightBlue = "lightBlue",
    yellow = "yellow",
    lime = "lime",
    pink = "pink",
    gray = "gray",
    lightGray = "lightGray",
    cyan = "cyan",
    purple = "purple",
    blue = "blue",
    brown = "brown",
    green = "green",
    red = "red",
    black = "black"
}

---@class ddoc.Aligned : ddoc
---@field align ddoc.Alignment

---@class ddoc.Colored : ddoc
---@field color ddoc.Color

---@class ddoc.ContentWrapper : ddoc
---@field content ddoc[]

---@class ddoc.TitleWrapper : ddoc
---@field title string

---@class ddoc.FooterWrapper : ddoc
---@field footer ddoc.Footer

---@class ddoc.Break.Line : ddoc
---@field what "linebreak"

---@class ddoc.Break.Page : ddoc
---@field what "pagebreak"

---@class ddoc.Text : ddoc.Aligned, ddoc.Colored
---@field text string
---@field what "text"

---@class ddoc.Pagenumber : ddoc.Aligned, ddoc.Colored
---@field what "pagenumber"

---@class ddoc.Chapternumber : ddoc.Aligned, ddoc.Colored
---@field what "chapternumber"

---@class ddoc.Chaptertitle : ddoc.Aligned, ddoc.Colored
---@field what "chaptertitle"

---@class ddoc.Span : ddoc.ContentWrapper
---@field what "span"
---@class ddoc.Paragraph : ddoc.ContentWrapper
---@field what "paragraph"
---@class ddoc.Chapter : ddoc.ContentWrapper, ddoc.TitleWrapper
---@field what "chapter"
---@class ddoc.Document : ddoc.ContentWrapper, ddoc.TitleWrapper, ddoc.FooterWrapper
---@field what "document"


---@alias ddoc.Level.Text ddoc.Text | ddoc.Break.Line | ddoc.Pagenumber | ddoc.Chapternumber | ddoc.Chaptertitle
---@alias ddoc.Level.Span ddoc.Span | ddoc.Level.Text
---@alias ddoc.Level.Paragraph ddoc.Paragraph | ddoc.Break.Page | ddoc.Level.Span
---@alias ddoc.Level.Chapter ddoc.Chapter | ddoc.Level.Paragraph
---@alias ddoc.Level.Any ddoc.Document | ddoc.Level.Chapter

---@alias ddoc.Title string|ddoc.Text|ddoc.Span|nil
---@alias ddoc.Footer ddoc.Level.Span|nil

---@type ddoc.Break.Line
local linebreak = {what = "linebreak"}
---@type ddoc.Break.Page
local pagebreak = {what = "pagebreak"}

--- Turns the given element into a string.
---@param elem string|ddoc -- The element to be stringified. Should be a string or a ddoc element.
---@return string
local function as_string(elem)
    if type(elem) == "string" then
        return elem
    elseif type(elem) == "table" then
        if elem.what == "text" then
            ---@cast elem ddoc.Text
            return elem.text
        elseif elem.what == "span" or elem.what == "paragraph" or elem.what == "chapter" or elem.what == "document" then
            ---@cast elem ddoc.ContentWrapper
            local str = ""
            for _, con in ipairs(elem.content) do
                str = str .. as_string(con)
            end
            return str
        elseif elem.what == "linebreak" then
            return "\n"
        elseif elem.what == "pagebreak" then
            return "\n\n[new page]\n"
        elseif elem.what == "pagenumber" then
            return "[pagenumber]"
        elseif elem.what == "chapternumber" then
            return "[chapternumber]"
        elseif elem.what == "chaptertitle" then
            return "[chaptertitle]"
        end
    end
    return tostring(elem)
end

--- Creates a text element with the given color and alignment.
---@param text string -- The text content.
---@param color string? -- The text color, from colors. Defaults to black.
---@param align ddoc.Alignment? -- The alignment of the text. Defaults to start.
---@return ddoc.Text
local function text(text, color, align)
    ---@type ddoc.Text
    return {
        text = text,
        color = color or Color.contrast,
        align = align or Alignment.start,
        what = "text",
    }
end

--- Creates a span of text with the given elements.
---@param ... ddoc -- The content of teh span. Ideally these are all ddoc.Text elements or linebreaks.
---@return ddoc.Span -- A span with the given content.
local function span(...)
    local content = {...}
    ---@type ddoc.Span
    return {
        content = content,
        what = "span"
    }
end

--- Creates a paragraph with the given elements.
---@param ... ddoc.Level.Span -- The content of the paragraph. Ideally these are all ddoc.Text elements or linebreaks.
---@return ddoc.Paragraph -- A paragraph with the given content.
local function paragraph(...)
    local content = {...}
    content[#content+1] = linebreak
    ---@type ddoc.Paragraph
    return {
        content = content,
        what = "paragraph"
    }
end

--- Creates a chapter with the given elements.
---@param title ddoc.Title -- The title of the chapter, or nil if it should be left out.
---@param ... ddoc.Level.Paragraph -- The content of the chapter.
---@return ddoc.Chapter -- A Chapter with the given content and title.
local function chapter(title, ...)
    local title_elem = nil
    local title_text = nil
    local content
    if title == nil then
        content = {...}
        content[#content+1] = pagebreak
    elseif type(title) == "table" then
        title_elem = title
        title_text = as_string(title)
        content = {title_elem, linebreak, ...}
        content[#content+1] = pagebreak
    else
        title_elem = text(tostring(title), Color.contrast, Alignment.center)
        title_text = tostring(title)
        content = {title_elem, linebreak, ...}
        content[#content+1] = pagebreak
    end
    ---@type ddoc.Chapter
    return {
        title = title_text or "",
        content = content,
        what = "chapter"
    }
end

--- Creates a document with the given content.
---@param title ddoc.Title -- The title of the document.
---@param print_title boolean -- If true, the title will be printed at the start of the document.
---@param footer ddoc.Footer -- The footer will be at the bottom of each page.
---@param ... ddoc.Level.Paragraph -- The content of the document
---@return ddoc.Document -- A Document with the given content, title and footer.
local function document(title, print_title, footer, ...)
    local title_elem = nil
    local title_text = nil
    local content
    if title == nil then
        content = {...}
    elseif type(title) == "table" then
        title_elem = title
        title_text = as_string(title)
        if print_title then
            content = {title_elem, linebreak, ...}
        else
            content = {...}
        end
    else
        title_elem = text(tostring(title), Color.contrast, Alignment.center)
        title_text = tostring(title)
        if print_title then
            content = {title_elem, linebreak, ...}
        else
            content = {...}
        end
    end
    ---@type ddoc.Document
    return {
        title = title_text or "",
        content = content,
        footer = footer,
        what = "document"
    }
end

--- Creates a pagenumber element.
---@param color? ddoc.Color
---@param align? ddoc.Alignment -- The alignment. Defaults to start.
---@return ddoc.Pagenumber -- A pagenumber element with the given alignment
local function pagenumber(color, align)
    ---@type ddoc.Pagenumber
    return {
        what = "pagenumber",
        align = align or Alignment.start,
        color = color or Color.contrast
    }
end

--- Creates a pagenumber element.
---@param color? ddoc.Color
---@param align? ddoc.Alignment -- The alignment. Defaults to start.
---@return ddoc.Chapternumber -- A pagenumber element with the given alignment
local function chapternumber(color, align)
    ---@type ddoc.Chapternumber
    return {
        what = "chapternumber",
        align = align or Alignment.start,
        color = color or Color.contrast
    }
end

--- Creates a pagenumber element.
---@param color? ddoc.Color
---@param align? ddoc.Alignment -- The alignment. Defaults to start.
---@return ddoc.Chaptertitle -- A pagenumber element with the given alignment
local function chaptertitle(color, align)
    ---@type ddoc.Chaptertitle
    return {
        what = "chaptertitle",
        align = align or Alignment.start,
        color = color or Color.contrast
    }
end

--- Escapes the string for safe use in elements.
---@param str string
---@return string safestring
---@see unescape
local function escape_element(str)
    local safe = str
    safe = string.gsub(safe, "(&)", "&amp;")

    safe = string.gsub(safe, "(<)", "&lt;")
    safe = string.gsub(safe, "(>)", "&gt;")
    safe = string.gsub(safe, "(\n)", "&nl;")
    safe = string.gsub(safe, "(\")", "&quot;")
    return safe
end

--- Escapes the string for safe use in quotes.
---@param str string
---@return string safestring
---@see unescape
local function escape_quote(str)
    local safe = str
    safe = string.gsub(safe, "(\\)", "\\\\")

    safe = string.gsub(safe, "(\n)", "\\n")
    safe = string.gsub(safe, "(\")", "\\\"")
    return safe
end

--- Unescapes an escaped element.
---@param str string
---@return string unsafe
---@see escape
local function unescape_element(str)
    local unsafe = str
    unsafe = string.gsub(unsafe, "(&lt;)", "<")
    unsafe = string.gsub(unsafe, "(&gt;)", ">")
    unsafe = string.gsub(unsafe, "(&nl;)", "\n")

    unsafe = string.gsub(unsafe, "(&amp;)", "&")
    return unsafe
end

--- Unescapes an escaped quote.
---@param str string
---@return string unsafe
---@see escape
local function unescape_quote(str)
    local unsafe = str
    unsafe = string.gsub(unsafe, "(\\\")", "\"")
    unsafe = string.gsub(unsafe, "(\\n)", "\n")

    unsafe = string.gsub(unsafe, "(\\\\)", "\\")
    return unsafe
end

--- Encodes the given ddoc to a string
---@param ddoc ddoc|string
---@param stack table -- the parents of ddoc
---@param indent integer
---@return string|nil encoded, nil|string error
local function encode(ddoc, stack, indent)
    for _, elem in ipairs(stack) do
        if elem == ddoc then
            return nil, "Recursive document"
        end
    end
    local str = ""
    local prefix = string.rep("  ", indent)
    if #stack == 0 then
        str = ("<!DOCTYPE ddoc.%s%s>\n"):format(ddoc.what:sub(1, 1):upper(), ddoc.what:sub(2))
    end
    stack[#stack+1] = ddoc
    if type(ddoc) == "string" then
        return escape_element(ddoc)
    elseif type(ddoc) ~= "table" then
        return nil, "Not a valid ddoc"
    elseif ddoc.what == "text" then
        ---@cast ddoc ddoc.Text
        str = str .. prefix .. ("<text color=\"%d\" align=\"%s\">\n  %s\n%s</text>"):format(ddoc.color, ddoc.align, prefix .. escape_element(ddoc.text), prefix)
    elseif ddoc.what == "linebreak" then
        str = str .. prefix .. "<linebreak/>"
    elseif ddoc.what == "pagebreak" then
        str = str .. prefix .. "<pagebreak/>"
    elseif ddoc.what == "chapternumber" then
        ---@cast ddoc ddoc.Chapternumber
        str = str .. prefix .. ("<chapternumber color=\"%d\" align=\"%s\"/>"):format(ddoc.color, ddoc.align)
    elseif ddoc.what == "chaptertitle" then
        ---@cast ddoc ddoc.Chaptertitle
        str = str .. prefix .. ("<chaptertitle color=\"%d\" align=\"%s\"/>"):format(ddoc.color, ddoc.align)
    elseif ddoc.what == "pagenumber" then
        ---@cast ddoc ddoc.Pagenumber
        str = str .. prefix .. ("<pagenumber color=\"%d\" align=\"%s\"/>"):format(ddoc.color, ddoc.align)
    elseif ddoc.what == "span" then
        ---@cast ddoc ddoc.Span
        str = str .. prefix .. "<span>\n"
        for _, elem in ipairs(ddoc.content) do
            local encoded, error = encode(elem, stack, indent+1)
            if encoded then
                str = str .. encoded .. "\n"
            else
                return nil, error
            end
        end
        str = str .. prefix .. "</span>"
    elseif ddoc.what == "paragraph" then
        ---@cast ddoc ddoc.Paragraph
        str = str .. prefix .. "<paragraph>\n"
        for _, elem in ipairs(ddoc.content) do
            local encoded, error = encode(elem, stack, indent+1)
            if encoded then
                str = str .. encoded .. "\n"
            else
                return nil, error
            end
        end
        str = str .. prefix .. "</paragraph>"
    elseif ddoc.what == "chapter" then
        ---@cast ddoc ddoc.Chapter
        str = str .. prefix .. ("<chapter title=\"%s\">\n"):format(escape_quote(ddoc.title))
        for _, elem in ipairs(ddoc.content) do
            local encoded, error = encode(elem, stack, indent+1)
            if encoded then
                str = str .. encoded .. "\n"
            else
                return nil, error
            end
        end
        str = str .. prefix .. "</chapter>"
    elseif ddoc.what == "document" then
        ---@cast ddoc ddoc.Document
        str = str .. prefix .. ("<document title=\"%s\">\n"):format(escape_quote(ddoc.title))
        if ddoc.footer then
            local encoded_footer, error = encode(ddoc.footer, stack, indent+2)
            if encoded_footer then
                str = str .. prefix .. ("  <footer>\n%s\n  %s</footer>\n"):format(encoded_footer, prefix)
            else
                return nil, "Error in footer encoding: " .. error
            end
        end
        for _, elem in ipairs(ddoc.content) do
            local encoded, error = encode(elem, stack, indent+1)
            if encoded then
                str = str .. encoded .. "\n"
            else
                return nil, error
            end
        end
        str = str .. prefix .. "</document>"
    end
    stack[#stack] = nil
    return str
end

--- Decodes a ddoc string to a ddoc
---@param str string
---@return boolean success, ddoc|string ...
local function parse(str)
    ---@type ddoc[]
    local ddocs = {}
    local pstr = ""
    ---@type ddoc[]
    local stack = {}
    local pos = 1
    local line = 1
    local document_section = "content"
    while pos <= #str do
        local substr = string.sub(str, pos)
        pstr = string.match(substr, "^([^<\n]+)")
        if pstr then
            local ws_start = string.match(pstr, "^(%s*)")
            local ws_end = string.match(pstr, "(%s*)$")
            if #ws_start + #ws_end < #pstr then
                local content = string.sub(pstr, #ws_start+1, #pstr - #ws_end)
                if #stack > 0 then
                    local last_elem = stack[#stack]
                    if last_elem["content"] ~= nil then
                        ---@cast last_elem ddoc.ContentWrapper
                        last_elem.content[#last_elem.content+1] = text(unescape_element(content))
                    end
                else
                    ddocs[#ddocs+1] = paragraph(text(unescape_element(content)))
                end
            end
            
            pos = pos + #pstr
        else
            local start = string.sub(substr, 1, 1)
            if start == "<" then
                if string.sub(substr, 1, 3) == "<--" then
                    --comment
                    local cmt_end = string.find(substr, "%-%->")
                    if cmt_end then
                        pos = pos + cmt_end + 3
                    else
                        pos = #str + 1
                    end
                else
                    local before, tag = string.match(substr, "^(<%s*)([/!]?[%w%.-_]+)")
                    if before and tag then
                        pos = pos + #before + #tag
                        local _, nls = string.gsub(before, "\n", " ")
                        line = line + nls
                        local attributes = {}
                        local closed = false
                        ---@type ddoc|nil
                        local elem
                        while string.sub(str, pos, pos) ~= ">" do
                            substr = string.sub(str, pos)
                            local whitespace, token = string.match(substr, "^(%s*)([%w%.-_]*)")
                            if whitespace and #token > 0 then
                                _, nls = string.gsub(whitespace, "\n", " ")
                                line = line + nls
                                pos = pos + #whitespace + #token
                                substr = string.sub(str, pos)
                                whitespace = string.match(substr, "^(%s*)=")
                                if whitespace then
                                    local key = token
                                    pos = pos + #whitespace + 1
                                    substr = string.sub(str, pos)
                                    whitespace, token = string.match(substr, "^(%s*)([%w%.-_\"]*)")
                                    if whitespace and #token > 0 then
                                        local quotestart = string.find(token, "\"")
                                        if quotestart then
                                            -- in quoted text
                                            pos = pos + #whitespace + quotestart
                                            substr = string.sub(str, pos)
                                            local skipped = 0
                                            local quoteend = 0
                                            while quoteend == 0 do
                                                local line = string.match(string.sub(substr, 1 + skipped), "^([^\n]*)")
                                                quoteend = string.find(line, "\"") or 0
                                                if quoteend == 0 then
                                                    return false, ("Error in line %d: Unclosed quotation marks"):format(line)
                                                else
                                                    local quote = string.sub(substr, 1, quoteend)
                                                    local end_of_quote = string.match(quote, "(\\+)\"$")
                                                    if end_of_quote and #end_of_quote % 2 == 1 then
                                                        -- escaped quotation marks
                                                        skipped = skipped + quoteend
                                                        quoteend = 0
                                                    else
                                                        quoteend = quoteend + skipped - 1
                                                    end
                                                end
                                            end
                                            local value = string.sub(str, pos, pos + quoteend-1)
                                            attributes[key] = unescape_quote(value)
                                            pos = pos + quoteend+1
                                        else
                                            local num = tonumber(token)
                                            if num then
                                                attributes[key] = num
                                            elseif token == "true" then
                                                attributes[key] = true
                                            elseif token == "false" then
                                                attributes[key] = false
                                            else
                                                attributes[key] = token
                                            end
                                            pos = pos + #whitespace + #token
                                        end
                                    elseif whitespace then
                                        _, nls = string.gsub(whitespace, "\n", " ")
                                        line = line + nls
                                        return false, ("Error in line %d: missing value for key %s"):format(line, key)
                                    else
                                        return false, ("Unknown error in line %d"):format(line)
                                    end
                                else
                                    attributes[#attributes+1] = token
                                end
                            elseif whitespace and #whitespace > 0 then
                                pos = pos + #whitespace
                                _, nls = string.gsub(whitespace, "\n", " ")
                            elseif string.sub(str, pos, pos+1) == "/>" then
                                closed = true
                                pos = pos + 1
                            else
                                return false, ("Error in line %d: unexpected token '%s'"):format(line, string.sub(str, pos, pos))
                            end
                        end
                        pos = pos + 1
                        substr = string.sub(str, pos)
                        if tag == "!DOCTYPE" then
                            local valid_types = {"ddoc.Document", "ddoc.Chapter", "ddoc.Paragraph", "ddoc.Span", "ddoc.Text"}
                            local is_valid = false
                            if type(attributes[1]) == "string" then
                                for _, t in ipairs(valid_types) do
                                    if attributes[1] == t then
                                        is_valid = true
                                    end
                                end
                            end
                            if not is_valid then
                                return false, ("Error in line %d: input is not a ddoc"):format(line)
                            end
                        elseif tag == "document" then
                            local title = attributes["title"]
                            if type(title) ~= "string" then
                                title = nil
                            end
                            ---@cast title string
                            ---@type ddoc.Document
                            elem = {
                                what = "document",
                                title = title,
                                footer = nil,
                                content = {}
                            }
                        elseif tag == "chapter" then
                            local title = attributes["title"]
                            if type(title) ~= "string" then
                                title = nil
                            end
                            ---@cast title string
                            ---@type ddoc.Chapter
                            elem = {
                                what = "chapter",
                                title = title,
                                content = {}
                            }
                        elseif tag == "span" then
                            ---@type ddoc.Span
                            elem = {
                                what = "span",
                                content = {}
                            }
                        elseif tag == "paragraph" then
                            ---@type ddoc.Paragraph
                            elem = {
                                what = "paragraph",
                                content = {}
                            }
                        elseif tag == "linebreak" then
                            closed = true
                            elem = linebreak
                        elseif tag == "pagebreak" then
                            closed = true
                            elem = pagebreak
                        elseif tag == "pagenumer" then
                            closed = true
                            ---@type ddoc.Pagenumber
                            elem = {
                                what = "pagenumber",
                                color = attributes["color"] or Color.contrast,
                                align = attributes["align"] or Alignment.start
                            }
                        elseif tag == "chapternumber" then
                            closed = true
                            ---@type ddoc.Chapternumber
                            elem = {
                                what = "chapternumber",
                                color = attributes["color"] or Color.contrast,
                                align = attributes["align"] or Alignment.start
                            }
                        elseif tag == "chaptertitle" then
                            closed = true
                            ---@type ddoc.Chaptertitle
                            elem = {
                                what = "chaptertitle",
                                color = attributes["color"] or Color.contrast,
                                align = attributes["align"] or Alignment.start
                            }
                        elseif tag == "footer" then
                            document_section = "footer"
                        elseif string.sub(tag, 1, 1) == "/" then
                            if tag == "/footer" then
                                document_section = "content"
                            elseif #tag > 1 then
                                local toclose = string.sub(tag, 2)
                                local found = false
                                for i = #stack, 1, -1 do
                                    if not found and stack[i].what == toclose then
                                        stack = {table.unpack(stack, 1, i-1)}
                                        found = true
                                    end
                                end
                            else
                                return false, ("Error in line %d: unexpected token '/'"):format(line)
                            end
                        else
                            ---@type ddoc.Text
                            elem = {
                                what = "text",
                                text = "",
                                align = attributes["align"] or Alignment.start,
                                color = attributes["color"] or Color.contrast
                            }
                            if not closed then
                                local end_tag_start, end_tag_end = string.find(substr, "(<%s*/%s*"..tag.."%s*>)")
                                if end_tag_start then
                                    local inner = string.sub(substr, 1, end_tag_start-1)
                                    local ws_start = string.match(inner, "^(%s*)")
                                    local ws_end = string.match(inner, "(%s*)$")
                                    if #ws_start + #ws_end < #inner then
                                        local text = string.sub(substr, #ws_start+1, #inner-#ws_end)
                                        elem.text = unescape_element(text)
                                    end
                                    pos = pos + end_tag_end + 1
                                else
                                    elem.text = unescape_element(substr)
                                    pos = #str + 1
                                end
                                closed = true
                            end
                        end
                        if elem ~= nil then
                            if #stack == 0 then
                                ddocs[#ddocs+1] = elem
                            else
                                local last_elem = stack[#stack]
                                if last_elem.what == "document" then
                                    ---@cast last_elem ddoc.Document
                                    if document_section == "content" then
                                        if last_elem["content"] then
                                            last_elem.content[#last_elem.content+1] = elem
                                        end
                                    elseif document_section == "footer" then
                                        ---@cast elem ddoc.Footer
                                        last_elem.footer = elem
                                    end
                                elseif last_elem["content"] then
                                    ---@cast last_elem ddoc.ContentWrapper
                                    last_elem.content[#last_elem.content+1] = elem
                                end
                            end
                            if not closed then
                                stack[#stack+1] = elem
                            end
                        end
                    else
                        local whitespace, token = string.match(substr, "^(<%s*)(%S)")
                        local _, nls = string.gsub(whitespace, "\n", " ")
                        line = line + nls
                        if whitespace and token then
                            local err = ("Error in line %d: unexpected token '%s' after <"):format(line, token)
                            local lineend = string.find(substr, "\n", #whitespace) or #substr + 1
                            err = err .. "\n[...]" .. string.sub(substr, #whitespace+1, math.min(#whitespace + 5, lineend - 1))
                            err = err .. "\n     " .. string.rep(" ", #whitespace) .. "^"
                            return false, err
                        else
                            return false, ("Error in line %d: unexpected end of input."):format(line)
                        end
                    end
                end
            elseif start == "\n" then
                line = line + 1
                pos = pos + 1
            else
                pos = pos + 1
            end
        end
    end
    if #ddocs > 0 then
        return true, table.unpack(ddocs)
    else
        return false, "Empty document"
    end
end

--- Encodes the ddoc and saves it to the file
---@param ddoc ddoc
---@param file ccTweaked.fs.path
---@return boolean success, string|nil error
local function save(ddoc, file)
    local str, err = encode(ddoc, {}, 0)
    if str == nil then
        return false, err
    end
    local handle, err = io.open(file, "w")
    if handle == nil then
        return false, err
    end
    handle:write(str)
    handle:close()
    return true
end

--- Loads and parses the given file.
---@param file ccTweaked.fs.path
---@return boolean success, ddoc|string ...
local function load(file)
    if not fs.exists(file) then
        return false, "file doesn't exist"
    end
    local str = ""
    for line in io.lines(file) do
        str = str .. line .. "\n"
    end
    return parse(str)
end

--- Encodes the given ddoc to a string
---@param ddoc ddoc
---@return string|nil encoded, string|nil error
local function encode_export(ddoc)
    return encode(ddoc, {}, 0)
end

return {
    text = text,
    span = span,
    paragraph = paragraph,
    chapter = chapter,
    document = document,
    linebreak = linebreak,
    pagebreak = pagebreak,
    pagenumber = pagenumber,
    chapternumber = chapternumber,
    chaptertitle = chaptertitle,
    Alignment = Alignment,
    as_string = as_string,
    encode = encode_export,
    parse = parse,
    load = load,
    save = save
}