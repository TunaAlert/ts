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
    as_string = as_string
}