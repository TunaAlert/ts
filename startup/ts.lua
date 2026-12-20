local completion = require("cc.shell.completion")
local ts = require("/programs/api/ts")

local programs = ts.getPrograms()

shell.setAlias("ts", "/programs/ts.lua")

shell.setCompletionFunction("programs/ts.lua", completion.build(
        {completion.choice, {"install", "remove", "upgrade", "update", "list", "config"}},
        function(shell, text, previous)
            if previous[2] == "upgrade" then
                return completion.choice(shell, text, previous, {"-"})
            elseif previous[2] == "install" then
                if text:sub(1, 1) == "-" then
                    return ""
                else
                    return completion.choice(shell, text, previous, programs)
                end
            elseif previous[2] == "remove" then
                return completion.choice(shell, text, previous, programs)
            elseif previous[2] == "list" then
                return completion.choice(shell, text, previous, {"programs", "repos"})
            elseif previous[2] == "config" then
                return completion.choice(shell, text, previous, {"repo-add", "repo-remove"})
            end
            return nil
        end,
        function(shell, text, previous)
            if previous[2] == "config" then
                return completion.choice(shell, text, previous, {"-github", "-url"})
            elseif previous[2] == "install" then
                if previous[3]:sub(1, 1) == "-" then
                    return completion.choice(shell, text, previous, programs)
                else
                    return completion.choice(shell, text, previous, {"-github", "-url"})
                end
            end
            return nil
        end,
        function(shell, text, previous)
            if previous[2] == "install" then
                if previous[3]:sub(1, 1) == "-" then
                    return completion.choice(shell, text, previous, {"-github", "-url"})
                end
            end
        end
        ))
