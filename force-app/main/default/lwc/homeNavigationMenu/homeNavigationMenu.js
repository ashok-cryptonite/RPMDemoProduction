import { LightningElement, api } from 'lwc';

export default class HomeNavigationMenu extends LightningElement {
    // Base site URL can be overridden from App Builder if needed
    @api baseUrl = 'https://smctrial--rmpdev.sandbox.my.site.com/california';

    handleNavigate(event) {
        const target = event.currentTarget?.dataset?.action; // Changed from 'target' to 'action'
        if (!target) {
            return;
        }

        // Build destination URL based on target
        let destination = this.baseUrl;
        switch (target) {
            case 'home':
                destination = this.baseUrl.endsWith('/') ? this.baseUrl.slice(0, -1) : this.baseUrl;
                break;
            case 'about':
                destination = `${this.normalizeBase(this.baseUrl)}/about-us`;
                break;
            case 'contact':
                destination = `${this.normalizeBase(this.baseUrl)}/contact-us`;
                break;
            case 'login':
                destination = `${this.normalizeBase(this.baseUrl)}/login`;
                break;
            default:
                destination = this.baseUrl;
        }

        // Navigate by setting window.location for Experience Cloud public site
        try {
            window.location.assign(destination);
        } catch (e) {
            // Fallback
            window.location.href = destination;
        }
    }

    normalizeBase(url) {
        if (!url) return '';
        return url.endsWith('/') ? url.slice(0, -1) : url;
    }
}