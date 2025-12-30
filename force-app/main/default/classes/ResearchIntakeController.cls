/**
 * @description Apex Controller for Caltrans Research Request Intake Form
 * Handles submission of research requests via Experience Cloud (public access)
 * Creates Case records with custom fields and links to research workflow
 * @author Salesforce
 * @date 2025-12-22
 */
public with sharing class ResearchIntakeController {
    /**
     * @description Enum for email operation status
     */
    public enum EMAIL_STATUS { SUCCESS, FAILURE }
    
    /**
     * @description Inner class to structure the return result
     */
    public class SubmitResult {
        @AuraEnabled public String caseId;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public Boolean success;
        @AuraEnabled public String message;
    }
    
    /**
     * @description Inner class to capture intake form data
     */
    public class RequestData {
        @AuraEnabled public String title;
        @AuraEnabled public String description;
        @AuraEnabled public String submitterName;
        @AuraEnabled public String email;
        @AuraEnabled public String organization;
        @AuraEnabled public String taskCategory;
        @AuraEnabled public Decimal proposedBudget;
        @AuraEnabled public String strategicAlignment;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public List<String> fundingSources;
        @AuraEnabled public List<String> fileIds; // ContentVersion Ids
    }
    
    /**
     * @description Submits a research request and creates a Case record
     * @param requestDataJson JSON string containing request form data
     * @return SubmitResult containing case ID and status
     */
    @AuraEnabled
    public static SubmitResult submitResearchProposal(String requestDataJson) {
        SubmitResult result = new SubmitResult();
        result.success = false;

        // Log a safe preview of the payload to aid troubleshooting
        String preview = requestDataJson == null ? 'null' : requestDataJson.left(Math.min(200, requestDataJson.length()));
        System.debug('submitResearchProposal payload preview (first 200 chars): ' + preview);

        // Early guard for null/blank input - do not attempt to parse
        if (String.isBlank(requestDataJson)) {
            result.message = 'No data received from form. Please fill out the required fields and try again.';
            return result;
        }

        RequestData requestData;
        // Defensive deserialize with specific error messages
        try {
            requestData = (RequestData) JSON.deserialize(requestDataJson, RequestData.class);
        } catch (System.JSONException je) {
            System.debug('JSON deserialization error: ' + je.getMessage());
            result.message = 'The submitted data could not be processed (invalid JSON). Please refresh the page and try again.';
            return result;
        } catch (Exception e) {
            System.debug('Unexpected error during JSON deserialize: ' + e.getMessage());
            result.message = 'An unexpected error occurred while reading your submission.';
            return result;
        }

        try {
            // Validate required fields
            validateRequestData(requestData);

            // Create Case record
            Case newCase = new Case();

            // Standard Case fields
            newCase.Subject = requestData.title;
            newCase.Description = requestData.description;
            newCase.SuppliedEmail = requestData.email;
            newCase.Status = 'New';
            newCase.Origin = 'Web';

            // Set Record Type if available
            try {
                Id recordTypeId = getRecordTypeId('Research_Request');
                if (recordTypeId != null) {
                    newCase.put('RecordTypeId', recordTypeId);
                }
            } catch (Exception e) {
                System.debug('Error setting Record Type: ' + e.getMessage());
            }

            // Map custom fields
            try {
                newCase.put('Submitter_Name__c', requestData.submitterName);
            } catch (Exception e) {
                System.debug('Field Submitter_Name__c not found: ' + e.getMessage());
            }

            try {
                newCase.put('Organization__c', requestData.organization);
            } catch (Exception e) {
                System.debug('Field Organization__c not found: ' + e.getMessage());
            }

            try {
                newCase.put('Task_Category__c', requestData.taskCategory);
            } catch (Exception e) {
                System.debug('Field Task_Category__c not found: ' + e.getMessage());
            }

            try {
                if (requestData.proposedBudget != null) {
                    newCase.put('Proposed_Budget__c', requestData.proposedBudget);
                }
            } catch (Exception e) {
                System.debug('Field Proposed_Budget__c not found: ' + e.getMessage());
            }

            try {
                newCase.put('Strategic_Alignment__c', requestData.strategicAlignment);
            } catch (Exception e) {
                System.debug('Field Strategic_Alignment__c not found: ' + e.getMessage());
            }

            try {
                if (requestData.startDate != null) {
                    newCase.put('Start_Date__c', requestData.startDate);
                }
            } catch (Exception e) {
                System.debug('Field Start_Date__c not found: ' + e.getMessage());
            }

            try {
                if (requestData.endDate != null) {
                    newCase.put('End_Date__c', requestData.endDate);
                }
            } catch (Exception e) {
                System.debug('Field End_Date__c not found: ' + e.getMessage());
            }

            // Convert funding sources list to semicolon-separated string
            try {
                if (requestData.fundingSources != null && !requestData.fundingSources.isEmpty()) {
                    newCase.put('Funding_Source__c', String.join(requestData.fundingSources, ';'));
                }
            } catch (Exception e) {
                System.debug('Field Funding_Source__c not found: ' + e.getMessage());
            }

            // Insert Case record
            insert newCase;
            System.debug('Case created with ID: ' + newCase.Id);

            // Link uploaded files to the Case
            System.debug('File IDs from request: ' + requestData.fileIds);
            if (requestData.fileIds != null && !requestData.fileIds.isEmpty()) {
                linkFilesToCase(newCase.Id, requestData.fileIds);
            } else {
                System.debug('No files to link - fileIds is null or empty');
            }

            // Refresh case to get CaseNumber
            newCase = [SELECT Id, CaseNumber FROM Case WHERE Id = :newCase.Id LIMIT 1];

            // Send confirmation email to submitter (best-effort, non-blocking for overall success)
            EMAIL_STATUS emailStatus = sendConfirmationEmailSafe(newCase, requestData);

            // Prepare success result
            result.success = true;
            result.caseId = newCase.Id;
            result.caseNumber = newCase.CaseNumber;
            result.message = 'Research request submitted successfully. Case Number: ' + newCase.CaseNumber 
                + (emailStatus == EMAIL_STATUS.FAILURE ? ' (Note: confirmation email could not be sent)' : '');
            return result;

        } catch (AuraHandledException ahe) {
            // Validation or expected business error
            result.message = ahe.getMessage();
            return result;
        } catch (Exception e) {
            System.debug('Error in submitResearchProposal: ' + e.getMessage());
            result.message = 'An unexpected error occurred while submitting your request.';
            return result;
        }
    }

    /**
     * @description Attempts to send a confirmation email to the submitter. 
     *              Never throws – returns status for UI messaging.
     *              Uses user mode operations and respects org email settings.
     */
    // Not exposed to Aura/LWC directly; keep as private helper without @AuraEnabled
    private static EMAIL_STATUS sendConfirmationEmailSafe(Case c, RequestData req) {
        try {
            if (req == null || String.isBlank(req.email)) {
                System.debug('Skipping email: No submitter email provided.');
                return EMAIL_STATUS.FAILURE;
            }
            // Basic email address sanity check
            if (!Pattern.matches('(?i)^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$', req.email)) {
                System.debug('Skipping email: Invalid email format - ' + req.email);
                return EMAIL_STATUS.FAILURE;
            }

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { req.email });
            mail.setSaveAsActivity(false);
            mail.setUseSignature(false);

            String subject = 'Caltrans Research Proposal Submitted - Case ' + (c != null ? c.CaseNumber : '');
            String body = 'Hello ' + (String.isBlank(req.submitterName) ? 'Research Submitter' : req.submitterName) + ',\n\n'
                + 'Thank you for submitting your research proposal to Caltrans.' + '\n'
                + 'We have received your request and created a Case for tracking.' + '\n\n'
                + 'Summary:' + '\n'
                + '- Title: ' + (req.title != null ? req.title : '') + '\n'
                + '- Case Number: ' + (c != null ? c.CaseNumber : '') + '\n'
                + '- Organization: ' + (req.organization != null ? req.organization : '') + '\n'
                + '- Category: ' + (req.taskCategory != null ? req.taskCategory : '') + '\n\n'
                + 'You will be contacted if additional information is required.' + '\n\n'
                + 'Regards,' + '\n'
                + 'Caltrans Research Team';

            mail.setSubject(subject);
            mail.setPlainTextBody(body);

            // Best-effort send – catch to avoid failing the transaction for email issues
            Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail }, false);
            if (results != null && results.size() > 0 && results[0].isSuccess()) {
                return EMAIL_STATUS.SUCCESS;
            } else {
                String errMsg = 'No result';
                if (results != null && results.size() > 0) {
                    Messaging.SendEmailError[] errs = results[0].getErrors();
                    if (errs != null && errs.size() > 0) {
                        errMsg = errs[0].getMessage();
                    }
                }
                System.debug('Email send failed: ' + errMsg);
                return EMAIL_STATUS.FAILURE;
            }
        } catch (Exception e) {
            System.debug('Error sending confirmation email: ' + e.getMessage());
            return EMAIL_STATUS.FAILURE;
        }
    }
    
    /**
     * @description Validates required request data fields
     * @param requestData The request data to validate
     */
    private static void validateRequestData(RequestData requestData) {
        List<String> errors = new List<String>();

        if (String.isBlank(requestData.title)) {
            errors.add('Request Title is required');
        }
        if (String.isBlank(requestData.description)) {
            errors.add('Description is required');
        }
        if (String.isBlank(requestData.submitterName)) {
            errors.add('Submitter Name is required');
        }
        if (String.isBlank(requestData.email)) {
            errors.add('Email is required');
        }
        if (String.isBlank(requestData.organization)) {
            errors.add('Organization is required');
        }
        if (String.isBlank(requestData.taskCategory)) {
            errors.add('Task Category is required');
        }
        if (String.isBlank(requestData.strategicAlignment)) {
            errors.add('Strategic Alignment is required');
        }

        // Date validation
        if (requestData.startDate != null && requestData.endDate != null) {
            if (requestData.startDate > requestData.endDate) {
                errors.add('End Date must be after Start Date');
            }
        }

        if (!errors.isEmpty()) {
            throw new AuraHandledException('Validation failed: ' + String.join(errors, ', '));
        }
    }
    
    /**
     * @description Gets Record Type ID by Developer Name
     * @param developerName Record Type Developer Name
     * @return Record Type ID or null if not found
     */
    private static Id getRecordTypeId(String developerName) {
        try {
            RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = :developerName LIMIT 1];
            return rt.Id;
        } catch (Exception e) {
            System.debug('Record Type not found: ' + developerName);
            return null;
        }
    }
    
    /**
     * @description Links uploaded files to the Case record via ContentDocumentLink
     * @param caseId The Case record ID
     * @param fileIds List of ContentDocument IDs from lightning-file-upload
     */
    private static void linkFilesToCase(Id caseId, List<String> fileIds) {
        try {
            System.debug('Linking files to case. Case ID: ' + caseId + ', File IDs: ' + fileIds);

            if (fileIds == null || fileIds.isEmpty()) {
                System.debug('No files to link');
                return;
            }

            List<ContentDocumentLink> links = new List<ContentDocumentLink>();

            // fileIds are ContentDocumentIds from lightning-file-upload
            for (String contentDocId : fileIds) {
                ContentDocumentLink link = new ContentDocumentLink();
                link.ContentDocumentId = contentDocId;
                link.LinkedEntityId = caseId;
                link.ShareType = 'V'; // Viewer permission
                link.Visibility = 'AllUsers'; // Visible to all users with access to the record
                links.add(link);
            }

            if (!links.isEmpty()) {
                insert links;
                System.debug('Successfully linked ' + links.size() + ' files to case');
            }
        } catch (Exception e) {
            System.debug('Error linking files to case: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            // Don't throw exception - file linking failure shouldn't prevent case creation
        }
    }
}