---@class ddoc
---@field what string

---@enum ddoc.Alignment
local Alignment = {
    start = "start",
    left = "left",
    center = "center",
    right = "right"
}

---@class ddoc.Aligned : ddoc
---@field align ddoc.Alignment

---@class ddoc.Colored : ddoc
---@field color ddoc.Alignment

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


---@alias ddoc.Level.Text ddoc.Text | ddoc.Break.Line | ddoc.Pagenumber
---@alias ddoc.Level.Span ddoc.Span | ddoc.Level.Text
---@alias ddoc.Level.Paragraph ddoc.Paragraph | ddoc.Break.Page | ddoc.Level.Span
---@alias ddoc.Level.Chapter ddoc.Chapter | ddoc.Level.Paragraph
---@alias ddoc.Level.Any ddoc.Document | ddoc.Level.Chapter

---@alias ddoc.Title string|ddoc.Text|ddoc.Span|nil
---@alias ddoc.Footer ddoc.Level.Span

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
        end
    end
    return tostring(elem)
end

--- Creates a text element with the given color and alignment.
---@param text string -- The text content.
---@param color integer? -- The text color, from colors. Defaults to black.
---@param align ddoc.Alignment? -- The alignment of the text. Defaults to start.
---@return ddoc.Text
local function text(text, color, align)
    if color == nil then
        color = colors.black
    end
    if align == nil then
        align = Alignment.start
    end
    return {
        text = text,
        color = color,
        align = align,
        what = "text",
    }
end

--- Creates a span of text with the given elements.
---@param ... ddoc -- The content of teh span. Ideally these are all ddoc.Text elements or linebreaks.
---@return ddoc.Span -- A span with the given content.
local function span(...)
    local content = {...}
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
        title_elem = text(tostring(title), colors.black, Alignment.center)
        title_text = tostring(title)
        content = {title_elem, linebreak, ...}
        content[#content+1] = pagebreak
    end
    return {
        title = title_text,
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
        title_elem = text(tostring(title), colors.black, Alignment.center)
        title_text = tostring(title)
        if print_title then
            content = {title_elem, linebreak, ...}
        else
            content = {...}
        end
    end
    return {
        title = title_text,
        content = content,
        footer = footer,
        what = "document"
    }
end

--- Creates a pagenumber element.
---@param align? ddoc.Alignment -- The alignment. Defaults to start.
---@return ddoc.Pagenumber -- A pagenumber element with the given alignment
local function pagenumber(align)
    if align == nil then
        align = Alignment.start
    end
    return {
        what = "pagenumber",
        align = align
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
---@param ddoc ddoc
---@param stack table -- the parents of ddoc
---@return string
local function encode(ddoc, stack)
    for _, elem in ipairs(stack) do
        if elem == ddoc then
            error("Recursive document")
        end
    end
    local str = ""
    local prefix = string.rep("  ", #stack)
    if #stack == 0 then
        str = ("<!DOCTYPE ddoc.%s%s>\n"):format(ddoc.what:sub(1, 1):upper(), ddoc.what:sub(2))
    end
    stack[#stack+1] = ddoc
    if type(ddoc) == "string" then
        return ddoc
    elseif ddoc.what == text then
        ---@cast ddoc ddoc.Text
        str = prefix .. ("<text color=\"%d\" align=\"%s\">\n%s\n</text>"):format(ddoc.color, ddoc.align, escape_element(ddoc.text))
    elseif ddoc.what == "linebreak" then
        str = prefix .. "<linebreak/>"
    elseif ddoc.what == "pagebreak" then
        str = prefix .. "<pagebreak/>"
    elseif ddoc.what == "chapternumber" then
        ---@cast ddoc ddoc.Chapternumber
        str = prefix .. ("<chapternumber color=\"%d\" align=\"%s\"/>"):format(ddoc.color, ddoc.align)
    elseif ddoc.what == "chaptertitle" then
        ---@cast ddoc ddoc.Chaptertitle
        str = prefix .. ("<chaptertitle color=\"%d\" align=\"%s\"/>"):format(ddoc.color, ddoc.align)
    elseif ddoc.what == "pagenumber" then
        ---@cast ddoc ddoc.Pagenumber
        str = prefix .. ("<pagenumber color=\"%d\" align=\"%s\"/>"):format(ddoc.color, ddoc.align)
    elseif ddoc.what == "span" then
        ---@cast ddoc ddoc.Span
        str = prefix .. "<span>\n"
        for _, elem in ddoc.content do
            str = str .. prefix .. encode(elem, stack) .. "\n"
        end
        str = str .. prefix .. "</span>"
    elseif ddoc.what == "paragraph" then
        ---@cast ddoc ddoc.Paragraph
        str = prefix .. "<paragraph>\n"
        for _, elem in ddoc.content do
            str = str .. prefix .. encode(elem, stack) .. "\n"
        end
        str = str .. prefix .. "</paragraph>"
    elseif ddoc.what == "chapter" then
        ---@cast ddoc ddoc.Chapter
        str = prefix .. ("<chapter title=\"%s\">\n"):format(escape_quote(ddoc.title))
        for _, elem in ddoc.content do
            str = str .. prefix .. encode(elem, stack) .. "\n"
        end
        str = str .. prefix .. "</chapter>"
    elseif ddoc.what == "document" then
        ---@cast ddoc ddoc.Document
        str = prefix .. ("<document title=\"%s\">\n"):format(escape_quote(ddoc.title))
        str = str .. prefix .. ("<footer>\n%s\n</footer>\n"):format(encode(ddoc.footer, stack))
        for _, elem in ddoc.content do
            str = str .. prefix .. encode(elem, stack) .. "\n"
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
    ---@type string
    local pstr = ""
    ---@type ddoc[]
    local stack = {}
    ---@type string
    local substr = ""
    ---@type integer
    local pos = 1
    while pos <= #str do
        substr = string.sub(str, pos)
        pstr = string.match(substr, "^([^<\n])")
        if pstr then
            if #stack > 0 then
                local last_elem = stack[#stack]
                if last_elem["content"] ~= nil then
                    ---@cast last_elem ddoc.ContentWrapper
                    last_elem.content[#last_elem.content+1] = text(unescape_element(pstr))
                elseif last_elem.what == "text" then
                    ---@cast last_elem ddoc.Text
                    last_elem.text = last_elem.text .. unescape_element(pstr)
                end
            else
                ddocs[#ddocs+1] = text(unescape_element(pstr))
            end
            pos = pos + #pstr
        else
            local start = string.sub(substr, 1, 1)
            if start == "<" then
                if string.sub(substr, 1, 3) == "<--" then
                    --comment
                    local cmt_end = string.find(substr, "-->")
                    if cmt_end > 0 then
                        pos = pos + cmt_end + 3
                    else
                        pos = #str + 1
                    end
                else
                    local tag = string.match(substr, "^<(%a+)")
                    if tag == nil then
                        --TODO
                    end
                end
            else
                pos = pos + 1
            end
        end
    end
    return true, table.unpack(ddocs)
end

--- Encodes the ddoc and saves it to the file
---@param ddoc ddoc
---@param file ccTweaked.fs.path
---@return boolean success
local function save(ddoc, file)
    local str = encode(ddoc, {})
    local handle = io.open(file, "w")
    if handle == nil then
        return false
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
---@return string
local function encode_export(ddoc)
    return encode(ddoc, {})
end

return {
    text = text,
    span = span,
    paragraph = paragraph,
    chapter = chapter,
    document = document,
    linebreak = linebreak,
    pagebreak = pagebreak,
    pagenumbers = pagenumber,
    Alignment = Alignment,
    as_string = as_string,
    encode = encode_export,
    parse = parse,
    load = load,
    save = save
}