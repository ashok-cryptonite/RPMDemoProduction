import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getNavigationMenuItems from '@salesforce/apex/NavigationMenuController.getNavigationMenuItems';

export default class NavigationBar extends NavigationMixin(LightningElement) {
    menuItems = [];
    error;

    /**
     * Wire method to retrieve navigation menu items from Apex
     */
    @wire(getNavigationMenuItems)
    wiredMenuItems({ error, data }) {
        if (data) {
            this.menuItems = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.menuItems = [];
            // Avoid console noise in production; keep a log for troubleshooting
            // eslint-disable-next-line no-console
            console.error('Error loading navigation menu items:', error);
        }
    }

    /**
     * Resolve a url suitable for NavigationMixin.Navigate.
     * For Experience Cloud relative paths (starting with '/'), generate a site-relative URL.
     */
    async resolveUrl(action) {
        if (!action) {
            return null;
        }
        try {
            // If it's an absolute URL (http/https), use as-is
            if (/^https?:\/\//i.test(action)) {
                return action;
            }
            // For site-relative path, generate proper URL
            if (action.startsWith('/')) {
                const generated = await this[NavigationMixin.GenerateUrl]({
                    type: 'standard__webPage',
                    attributes: {
                        url: action
                    }
                });
                return generated || action;
            }
            // Fallback to treat as-is
            return action;
        } catch (e) {
            return action;
        }
    }

    /**
     * Handle navigation when a menu item is clicked
     * @param {Event} event - Click event from menu item
     */
    async handleNavigation(event) {
        event.preventDefault();

        const anchor = event.currentTarget;
        const action = anchor?.dataset?.action;
        const target = anchor?.dataset?.target;

        if (!action) {
            return;
        }

        const url = await this.resolveUrl(action);

        // Open in new tab/window when target === '_blank'
        if (target === '_blank') {
            // window.open is allowed for webPage navigation when user-initiated
            // eslint-disable-next-line no-undef
            window.open(url, '_blank');
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url
            }
        });
    }
}