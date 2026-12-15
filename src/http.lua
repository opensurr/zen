-- HTTP for executors: syn.request, http.request, http_request, request or fluxus.request.
local M = {}

local function requestFunction()
	if type(syn) == "table" and type(syn.request) == "function" then
		return syn.request
	end
	if type(http) == "table" and type(http.request) == "function" then
		return http.request
	end
	if type(http_request) == "function" then
		return http_request
	end
	if type(request) == "function" then
		return request
	end
	if type(fluxus) == "table" and type(fluxus.request) == "function" then
		return fluxus.request
	end
	return nil
end

function M.available()
	return requestFunction() ~= nil
end

local function isLocalAddress(url)
	local host = url:match("^https?://([^/:]+)")
	if not host then
		return false
	end
	return host == "localhost" or host:match("^127%.") ~= nil or host:match("^10%.") ~= nil
		or host:match("^192%.168%.") ~= nil or host:match("^172%.(%d+)%.") ~= nil
end

local function looksLikeTls(err)
	local e = tostring(err or ""):lower()
	return e:find("ssl") ~= nil or e:find("tls") ~= nil or e:find("certificate") ~= nil or e:find("handshake") ~= nil
end

local rawRequest

-- opts: { url = string, method = "GET"|"POST", headers = table, body = string }
-- returns: ok (bool), status (number), body (string), error (string or nil)
function M.request(opts)
	local ok, status, body, err = rawRequest(opts)
	-- Ollama and Automatic1111 on your own network speak plain HTTP. If an https link fails with a
	-- TLS error for a local address, try the same address over http once.
	if not ok and opts.url:match("^https://") and isLocalAddress(opts.url) and looksLikeTls(err) then
		local plain = opts.url:gsub("^https://", "http://")
		return rawRequest(setmetatable({ url = plain }, { __index = opts }))
	end
	return ok, status, body, err
end

rawRequest = function(opts)
	local fn = requestFunction()
	if not fn then
		return false, 0, "", "No HTTP function found. Use an executor that has syn.request, http.request or request."
	end
	local ok, res = pcall(fn, {
		Url = opts.url,
		Method = opts.method or "GET",
		Headers = opts.headers or {},
		Body = opts.body,
	})
	if not ok then
		return false, 0, "", tostring(res)
	end
	if type(res) ~= "table" then
		return false, 0, "", "The request returned nothing."
	end
	local status = tonumber(res.StatusCode) or 0
	local body = tostring(res.Body or "")
	if status >= 200 and status < 300 then
		return true, status, body, nil
	end
	return false, status, body, "Server answered HTTP " .. tostring(status) .. ": " .. body:sub(1, 160)
end

-- Plain download (used for assets). Falls back to HttpGet.
function M.get(url)
	local ok, _, body, err = M.request({ url = url, method = "GET" })
	if ok then
		return body
	end
	local okGet, direct = pcall(function()
		return game:HttpGet(url)
	end)
	if okGet and direct then
		return direct
	end
	error(err or "download failed")
end

return M
