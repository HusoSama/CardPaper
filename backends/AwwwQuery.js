function findOutput(text, output) {
    let namespaces;
    try {
        namespaces = JSON.parse(text);
    } catch (error) {
        return null;
    }
    if (!namespaces || typeof namespaces !== "object" || Array.isArray(namespaces))
        return null;

    const matches = [];
    for (const outputs of Object.values(namespaces)) {
        if (!Array.isArray(outputs))
            continue;
        for (const entry of outputs) {
            if (entry?.name === output)
                matches.push(entry.displaying);
        }
    }
    const state = matches.length === 1 ? matches[0] : null;
    if (typeof state?.image === "string" && state.image.startsWith("/"))
        return { image: state.image };
    if (typeof state?.color === "string" && /^[0-9a-f]{6}$/i.test(state.color))
        return { color: state.color };
    return null;
}
