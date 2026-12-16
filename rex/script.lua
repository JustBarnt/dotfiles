local is_windows = package.config:sub(1, 1) == "\\"

rex.log("Are we on windows: " .. tostring(is_windows))
