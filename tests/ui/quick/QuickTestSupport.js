.pragma library

// Helpers shared by the Quick tests that capture screens. Import with:
//     import "QuickTestSupport.js" as Support
// Functions that wait take the TestCase as their first parameter.

// True when no view under the item is moving and no scroll bar is halfway through its fade.
function capturesAreSettled(item) {
    if (!item)
        return true;
    if (item.moving === true)
        return false;
    if (item.policy !== undefined && item.size !== undefined && item.contentItem && item.contentItem.opacity !== 0 && item.contentItem.opacity !== 1)
        return false;
    for (let index = 0; index < item.children.length; ++index) {
        if (!capturesAreSettled(item.children[index]))
            return false;
    }
    return true;
}

// Waits until the views of the item (usually the window, with its popups) and their scroll bars are at rest.
function capturesSettled(testCase, item) {
    testCase.tryVerify(function () {
        return capturesAreSettled(item);
    }, 2000, "the views and scroll bars stopped moving");
}

// Every flickable shown under the item. The optional second argument collects the result.
function scrollers(item, found) {
    if (found === undefined)
        found = [];
    if (!item.visible)
        return found;
    if (item.flickableDirection !== undefined && item.contentY !== undefined)
        found.push(item);
    const items = item.children || [];
    for (let index = 0; index < items.length; ++index)
        scrollers(items[index], found);
    return found;
}

// The vertical scroll bar attached to a view, or null.
function verticalBar(view) {
    const children = view.children;
    for (let index = 0; index < children.length; ++index) {
        const child = children[index];
        if (child.orientation === 2 && child.size !== undefined) // Qt.Vertical
            return child;
    }
    return null;
}

// True when no view moves and every bar is at rest. Without options the views are every flickable under the roots.
//   options.views: explicit views (or a function returning them) to check instead of discovering them; hidden or
//   missing ones are skipped;
//   options.targetOpacity(view, bar): the opacity the bar must have reached, instead of any resting value (0 or 1).
function scrollBarsAreSettled(roots, options) {
    const opts = options || {};
    let views = typeof opts.views === "function" ? opts.views() : opts.views;
    if (views === undefined) {
        views = [];
        const resolved = typeof roots === "function" ? roots() : roots;
        for (const root of Array.isArray(resolved) ? resolved : [resolved])
            views = views.concat(scrollers(root, []));
    }
    for (const view of views) {
        if (view === null || view === undefined || !view.visible)
            continue;
        if (view.moving)
            return false;
        const bar = verticalBar(view);
        if (!bar || !bar.contentItem)
            continue;
        const opacity = bar.contentItem.opacity;
        if (opts.targetOpacity) {
            if (opacity !== opts.targetOpacity(view, bar))
                return false;
        } else if (opacity !== 0 && opacity !== 1) {
            return false;
        }
    }
    return true;
}

// Waits until the scroll bars under the roots stopped fading. The roots are an item, an array of items, or a function
// returning either, which is called again on every try (for popups that open late).
function scrollBarsSettled(testCase, roots, options) {
    testCase.tryVerify(function () {
        return scrollBarsAreSettled(roots, options);
    }, 2000, "the scroll bars stopped fading");
}
