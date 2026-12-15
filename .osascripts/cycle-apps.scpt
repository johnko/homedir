-- Add any app names you want to skip to this list
set excludedApps to {"Finder"}

tell application "System Events"
	set rawAppNames to name of every application process whose background only is false
	set frontApp to name of first application process whose frontmost is true
end tell

-- Filter out excluded apps outside the System Events block
set appNames to {}
repeat with appName in rawAppNames
	set nameStr to appName as string
	if nameStr is not in excludedApps then
		set end of appNames to nameStr
	end if
end repeat

-- Sort alphabetically so the cycle order doesn't shift as z-order changes
set sortedApps to my sortList(appNames)
set appCount to count of sortedApps

-- If no non-excluded apps are open, do nothing
if appCount is 0 then return
-- If only 1 non-excluded app is open and you're already on it, do nothing
if appCount is 1 and (item 1 of sortedApps is frontApp) then return

-- Find current app position and pick the next one (wrapping around)
set nextIndex to 1
repeat with i from 1 to appCount
	if item i of sortedApps is frontApp then
		set nextIndex to (i mod appCount) + 1
		exit repeat
	end if
end repeat

set targetApp to item nextIndex of sortedApps
tell application targetApp to activate

-- Send macOS banner notification showing the active app and position in cycle
try
	display notification ("Switched to " & targetApp) with title "App Switcher" subtitle (nextIndex & " of " & appCount as string)
end try

-- Simple bubble sort handler for AppleScript lists
on sortList(theList)
	set listCount to count of theList
	repeat with i from 1 to (listCount - 1)
		repeat with j from (i + 1) to listCount
			if item j of theList < item i of theList then
				set temp to item i of theList
				set item i of theList to item j of theList
				set item j of theList to temp
			end if
		end repeat
	end repeat
	return theList
end sortList
