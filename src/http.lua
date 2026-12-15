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

-- opts: { url = string, method = "GET"|"POST", headers = table, body = string }
-- returns: ok (bool), status (number), body (string), error (string or nil)
function M.request(opts)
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
