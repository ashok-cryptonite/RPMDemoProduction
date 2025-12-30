/**
 * @description Controller class for Navigation Menu component
 * Retrieves navigation menu items with their actions for Experience Cloud
 */
public without sharing class NavigationMenuController {
    
    /**
     * @description Wrapper class for navigation menu items
     */
    public class NavigationMenuItem {
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String action { get; set; }
        @AuraEnabled
        public String icon { get; set; }
        @AuraEnabled
        public String target { get; set; }
        
        public NavigationMenuItem(String label, String action, String icon, String target) {
            this.label = label;
            this.action = action;
            this.icon = icon;
            this.target = target;
        }
    }
    
    /**
     * @description Retrieves the navigation menu items
     * @return List of NavigationMenuItem objects
     */
    @AuraEnabled(cacheable=true)
    public static List<NavigationMenuItem> getNavigationMenuItems() {
        try {
            List<NavigationMenuItem> menuItems = new List<NavigationMenuItem>();
            
            // Add menu items for Caltrans navigation
            menuItems.add(new NavigationMenuItem(
                'News',
                '/news',
                'utility:news',
                '_self'
            ));
            
            menuItems.add(new NavigationMenuItem(
                'Work with Caltrans',
                '/work-with-caltrans',
                'utility:work_order',
                '_self'
            ));
            
            menuItems.add(new NavigationMenuItem(
                'Programs',
                '/programs',
                'utility:apps',
                '_self'
            ));
            
            menuItems.add(new NavigationMenuItem(
                'Caltrans near me',
                '/caltrans-near-me',
                'utility:location',
                '_self'
            ));
            
            return menuItems;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving navigation menu items: ' + e.getMessage());
        }
    }
}