const inventory = document.getElementById("inventory");

function CreateElement(class_name, text) {
	const element = document.createElement("div");
	element.className = class_name;
	if (text !== undefined) element.textContent = text;

	return element;
}

function CreateItem(item) {
	const element = CreateElement("item");

	// Only shows the image if selected
	if (item.is_selected) {
		const thumbnail = CreateElement("thumbnail");

		if (item.image) {
			const image = document.createElement("img");
			image.src = item.image;

			// Removes the image if failed to load
			image.onerror = () => image.remove();
			thumbnail.append(image);
		}

		element.append(thumbnail);
	}

	element.append(CreateElement("name", item.name));

	return element;
}

// Register for Show custom event (from Lua)
Events.Subscribe("Show", (groups) => {
	inventory.replaceChildren(...groups.map((group, index) => {
		// Note: empty Lua tables may come as object
		const items = Array.isArray(group) ? group : [];
		const is_open = items.some((item) => item.is_selected);

		const element = CreateElement("group" + (is_open ? " open" : "") + (items.length === 0 ? " empty" : ""));

		const key = CreateElement("key", index + 1);

		// If opened, puts the number inside the first item
		if (is_open) {
			element.append(...items.map(CreateItem));
			element.firstChild.prepend(key);
		} else {
			element.append(key);
		}

		return element;
	}));

	inventory.classList.add("visible");
});

Events.Subscribe("Hide", () => inventory.classList.remove("visible"));
