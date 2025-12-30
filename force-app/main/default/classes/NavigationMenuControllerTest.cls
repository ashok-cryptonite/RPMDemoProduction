/**
 * @description Test class for NavigationMenuController
 * Provides comprehensive test coverage for navigation menu functionality
 */
@isTest
private class NavigationMenuControllerTest {
    
    /**
     * @description Test successful retrieval of navigation menu items
     */
    @isTest
    static void testGetNavigationMenuItems_Success() {
        // Test
        Test.startTest();
        List<NavigationMenuController.NavigationMenuItem> menuItems = 
            NavigationMenuController.getNavigationMenuItems();
        Test.stopTest();
        
        // Verify
        System.assertNotEquals(null, menuItems, 'Menu items should not be null');
        System.assertEquals(4, menuItems.size(), 'Should return 4 menu items');
        
        // Verify first menu item - News
        NavigationMenuController.NavigationMenuItem newsItem = menuItems[0];
        System.assertEquals('News', newsItem.label, 'First item should be News');
        System.assertEquals('/news', newsItem.action, 'News action should be /news');
        System.assertEquals('utility:news', newsItem.icon, 'News icon should be utility:news');
        System.assertEquals('_self', newsItem.target, 'Target should be _self');
        
        // Verify second menu item - Work with Caltrans
        NavigationMenuController.NavigationMenuItem workItem = menuItems[1];
        System.assertEquals('Work with Caltrans', workItem.label, 'Second item should be Work with Caltrans');
        System.assertEquals('/work-with-caltrans', workItem.action, 'Work with Caltrans action should be /work-with-caltrans');
        System.assertEquals('utility:work_order', workItem.icon, 'Work with Caltrans icon should be utility:work_order');
        
        // Verify third menu item - Programs
        NavigationMenuController.NavigationMenuItem programsItem = menuItems[2];
        System.assertEquals('Programs', programsItem.label, 'Third item should be Programs');
        System.assertEquals('/programs', programsItem.action, 'Programs action should be /programs');
        System.assertEquals('utility:apps', programsItem.icon, 'Programs icon should be utility:apps');
        
        // Verify fourth menu item - Caltrans near me
        NavigationMenuController.NavigationMenuItem nearMeItem = menuItems[3];
        System.assertEquals('Caltrans near me', nearMeItem.label, 'Fourth item should be Caltrans near me');
        System.assertEquals('/caltrans-near-me', nearMeItem.action, 'Caltrans near me action should be /caltrans-near-me');
        System.assertEquals('utility:location', nearMeItem.icon, 'Caltrans near me icon should be utility:location');
    }
    
    /**
     * @description Test that menu items are cacheable (can be called multiple times)
     */
    @isTest
    static void testGetNavigationMenuItems_Cacheable() {
        // Test
        Test.startTest();
        List<NavigationMenuController.NavigationMenuItem> menuItems1 = 
            NavigationMenuController.getNavigationMenuItems();
        List<NavigationMenuController.NavigationMenuItem> menuItems2 = 
            NavigationMenuController.getNavigationMenuItems();
        Test.stopTest();
        
        // Verify both calls return the same number of items
        System.assertEquals(menuItems1.size(), menuItems2.size(), 
            'Multiple calls should return consistent results');
        System.assertEquals(4, menuItems1.size(), 'Should return 4 menu items');
    }
    
    /**
     * @description Test NavigationMenuItem wrapper class constructor
     */
    @isTest
    static void testNavigationMenuItem_Constructor() {
        // Test
        Test.startTest();
        NavigationMenuController.NavigationMenuItem item = 
            new NavigationMenuController.NavigationMenuItem(
                'Test Label',
                '/test-action',
                'utility:test',
                '_blank'
            );
        Test.stopTest();
        
        // Verify
        System.assertEquals('Test Label', item.label, 'Label should be set correctly');
        System.assertEquals('/test-action', item.action, 'Action should be set correctly');
        System.assertEquals('utility:test', item.icon, 'Icon should be set correctly');
        System.assertEquals('_blank', item.target, 'Target should be set correctly');
    }
    
    /**
     * @description Test that all menu items have required properties
     */
    @isTest
    static void testGetNavigationMenuItems_AllPropertiesSet() {
        // Test
        Test.startTest();
        List<NavigationMenuController.NavigationMenuItem> menuItems = 
            NavigationMenuController.getNavigationMenuItems();
        Test.stopTest();
        
        // Verify all items have required properties
        for (NavigationMenuController.NavigationMenuItem item : menuItems) {
            System.assertNotEquals(null, item.label, 'Label should not be null');
            System.assertNotEquals('', item.label, 'Label should not be empty');
            System.assertNotEquals(null, item.action, 'Action should not be null');
            System.assertNotEquals('', item.action, 'Action should not be empty');
            System.assertNotEquals(null, item.icon, 'Icon should not be null');
            System.assertNotEquals('', item.icon, 'Icon should not be empty');
            System.assertNotEquals(null, item.target, 'Target should not be null');
        }
    }
}