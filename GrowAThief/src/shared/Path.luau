--!strict
-- A polyline measured once; position by fraction 0..1. Used by the server for checks and by the client for drawing.
local MapData = require(script.Parent.MapData)
local Path = {}
export type Path = { points: { Vector3 }, at: { number }, length: number }

function Path.new(points: { Vector3 }): Path
	local at, length = { 0 }, 0
	for i = 2, #points do
		length += (points[i] - points[i - 1]).Magnitude
		at[i] = length
	end
	return { points = points, at = at, length = math.max(length, 0.01) }
end

function Path.at(path: Path, fraction: number): (Vector3, Vector3)
	local s = math.clamp(fraction, 0, 1) * path.length
	for i = 2, #path.points do
		if s <= path.at[i] or i == #path.points then
			local a, b = path.points[i - 1], path.points[i]
			local len = path.at[i] - path.at[i - 1]
			if len > 0.001 then return a:Lerp(b, (s - path.at[i - 1]) / len), (b - a) / len end
		end
	end
	return path.points[#path.points], Vector3.zAxis
end

function Path.spot(yard: number, spot: Vector3): Vector3
	return (MapData.Yards[yard] * CFrame.new(spot)).Position
end

function Path.toBuilding(yard: number, building: string): { Vector3 }
	local points = table.clone(MapData.route(yard, building))
	table.insert(points, 1, Path.spot(yard, MapData.Spots.spawn))
	return points
end

function Path.toYard(from: number, to: number, slot: number): { Vector3 }
	local a, b = MapData.route(from, "kiosk"), MapData.route(to, "kiosk")
	local shelf = Path.spot(to, MapData.Spots.shelves[slot] * Vector3.new(0, 1, 1))
	return { Path.spot(from, MapData.Spots.spawn), a[1], a[2], b[2], b[1], shelf }
end

-- Is the world position inside the yard?
function Path.inYard(yard: number, position: Vector3, half: number): boolean
	local p = MapData.Yards[yard]:PointToObjectSpace(position)
	return math.abs(p.X) <= half and math.abs(p.Z) <= half
end

return Path
