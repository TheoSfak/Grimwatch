-- What the "?" book knows. Each entry shows itself once as a small card, the first time somebody meets
-- the thing (Book.client.luau finds out when), and stays in the book. The server keeps what was met.
-- Picture: an item (ItemLook), a creature (ReplicatedStorage.Models), or a sign for what has no body.
-- Urgent: it may come before others that wait.

return {
	{ Id = "Lantern", Title = "Lantern", Text = "Light it in the dark. It keeps the cold away, and the fire fills it again", Picture = { Item = "Lantern" } },
	{ Id = "Wolf", Title = "Wolf", Text = "It crouches before it bites. Hit, step back, hit again", Picture = { Model = "Wolf" }, Urgent = true },
	{ Id = "RawMeat", Title = "Raw meat", Text = "It makes you ill. Roast it at the fire first", Picture = { Item = "RawMeat" } },
	{ Id = "Berries", Title = "Berries", Text = "A small bite. Bushes grow new ones every night", Picture = { Item = "Berries" } },
	{ Id = "Cold", Title = "Cold", Text = "Nights and rain freeze you. Get to a fire or under a roof", Picture = { Sign = "❄️" }, Urgent = true },
	{ Id = "Rain", Title = "Rain", Text = "It makes you cold, and powder guns may fail", Picture = { Sign = "🌧️" } },
	{ Id = "Fog", Title = "Deadly fog", Text = "It eats your health. Turn back. A bigger fire pushes it away", Picture = { Sign = "🌫️" }, Urgent = true },
	{ Id = "Friend", Title = "A fallen friend", Text = "Go to the body with a bandage or a medkit and hold the button", Picture = { Item = "Bandage" }, Urgent = true },
	{ Id = "Pelt", Title = "Pelt", Text = "One pelt makes a bandage at the craft table", Picture = { Item = "Pelt" } },
	{ Id = "Iron", Title = "Iron ore", Text = "For tools at the craft table. The smithy melts two into one bar", Picture = { Item = "Iron" } },
	{ Id = "Coal", Title = "Coal", Text = "Burns more than twice as long as a log. The smithy needs it too", Picture = { Item = "Coal" } },
	{ Id = "House", Title = "Old houses", Text = "Chests with loot, and sometimes traps. Look at the floor first", Picture = { Sign = "🏚️" } },
	{ Id = "Bell", Title = "Keep bell", Text = "Ring it at dusk: night comes at once and counts one more", Picture = { Sign = "🔔" } },
	{ Id = "Child", Title = "Lost child", Text = "Beat the keepers with the collars, take the key, carry the child home", Picture = { Model = "Wren" } },
	{ Id = "Goblin", Title = "Goblins", Text = "They come in groups and steal. The fire scares them", Picture = { Model = "Goblin" }, Urgent = true },
	{ Id = "Bear", Title = "Bear", Text = "Strong but slow. Leave it alone without a sword", Picture = { Model = "Bear" }, Urgent = true },
	{ Id = "Boar", Title = "Wild boar", Text = "It scrapes the ground, then charges. Step aside so that it hits a tree", Picture = { Model = "Boar" }, Urgent = true },
	{ Id = "Spider", Title = "Giant spider", Text = "It spits web and its bite is venom. Bandages stop the venom", Picture = { Model = "Spider" }, Urgent = true },
	{ Id = "Rook", Title = "Cinder rook", Text = "Leave the red ring before the coal falls. After its dive it sits: strike then, or shoot it down", Picture = { Model = "Rook" }, Urgent = true },
	{ Id = "Gargoyle", Title = "Ruin gargoyle", Text = "Its wings stop blows from the front. Jump when it slams the ground, then strike", Picture = { Model = "Gargoyle" }, Urgent = true },
	{ Id = "AshQuill", Title = "Ash quill", Text = "For fire bolts at the craft table", Picture = { Item = "AshQuill" } },
	{ Id = "StoneShard", Title = "Gilded stone", Text = "For the gilt shield and the stone watcher", Picture = { Item = "StoneShard" } },
	{ Id = "Silk", Title = "Spider silk", Text = "For the web snare, the silk mantle and better dressings", Picture = { Item = "Silk" } },
	{ Id = "Orc", Title = "Orc", Text = "Step aside when it lifts its club, then hit", Picture = { Model = "Orc" }, Urgent = true },
	{ Id = "Raider", Title = "The Oathbroken", Text = "They attack the keep every 12 nights, stronger each time. They drop sigils for the best gear", Picture = { Model = "Raider" }, Urgent = true },
	{ Id = "King", Title = "The Hollow King", Text = "He walks at night and fears light. Stay by the fire or hold up your lantern", Picture = { Model = "King" }, Urgent = true },
	{ Id = "Copper", Title = "Copper ore", Text = "Melt it in the smithy. Copper bars make clever machines", Picture = { Item = "Copper" } },
	{ Id = "Gold", Title = "Gold ore", Text = "Rare. Gold bars count on the board in the lobby", Picture = { Item = "Gold" } },
	{ Id = "Powder", Title = "Black powder", Text = "For guns and kegs. Keep it for the raids", Picture = { Item = "Powder" } },
	{ Id = "Sigil", Title = "Oath sigil", Text = "For the best gear, and two of them open the catacombs", Picture = { Item = "Sigil" } },
	{ Id = "Stone", Title = "Oathstone", Text = "Wake it with coal and iron. It brings you home once a night", Picture = { Sign = "🪨" } },
}
