/**
 * @description LWC Component for Caltrans Research Proposal Intake Form
 * Public-facing form for Experience Cloud (no login required)
 * Integrates with ResearchIntakeController Apex class
 * @author Salesforce
 * @date 2025-12-22
 */
import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import submitResearchProposal from '@salesforce/apex/ResearchIntakeController.submitResearchProposal';

export default class ResearchIntakeForm extends LightningElement {
    @api title = 'Caltrans Research Proposal Intake Form';
    /** Optional: auto refresh the page after a successful submit (Experience Cloud stability) */
    @api autoRefreshOnSuccess = false;
    /** Internal success banner data */
    @track lastCreatedCaseNumber;
    @track lastCreatedCaseId;
    // Track form data reactively
    @track formData = {
        title: '',
        description: '',
        submitterName: '',
        email: '',
        organization: '',
        taskCategory: '',
        proposedBudget: null,
        startDate: null,
        endDate: null,
        fundingSources: [],
        strategicAlignment: '',
        fileIds: []
    };

    // Loading state for async operations
    @track isLoading = false;

    // Task Category picklist options
    // Values must match EXACTLY with Salesforce picklist API values
    taskCategoryOptions = [
        { label: 'Advanced Research', value: 'Advanced Research' },
        { label: 'Structures', value: 'Structures' },
        { label: 'Maintenance', value: 'Maintenance' },
        { label: 'Environmental', value: 'Environmental' },
        { label: 'Transportation Safety & Mobility', value: 'Transportation Safety & Mobility' },
        { label: 'Planning / Policy / Programming', value: 'Planning / Policy / Programming' },
        { label: 'Design', value: 'Design' },
        { label: 'Construction', value: 'Construction' },
        { label: 'Pavement', value: 'Pavement' }
    ];

    // Funding Sources dual-listbox options
    fundingSourceOptions = [
        { label: 'State Budget', value: 'State Budget' },
        { label: 'Federal Grant', value: 'Federal Grant' },
        { label: 'Caltrans Internal', value: 'Caltrans Internal' },
        { label: 'University Grant', value: 'University Grant' },
        { label: 'Industry Partner', value: 'Industry Partner' }
    ];

    // Strategic Alignment picklist options
    strategicAlignmentOptions = [
        { label: 'Safety', value: 'Safety' },
        { label: 'Mobility', value: 'Mobility' },
        { label: 'Delivery', value: 'Delivery' },
        { label: 'Stewardship', value: 'Stewardship' },
        { label: 'Service', value: 'Service' }
    ];

    /**
     * @description Handles input field changes
     * @param {Event} event - Input change event
     */
    handleInputChange(event) {
        const field = event.target.name;
        const value = event.target.value;

        // Create a new object to trigger reactivity
        this.formData = {
            ...this.formData,
            [field]: field === 'proposedBudget' 
                ? (value ? parseFloat(value) : null)
                : value
        };

        console.log(`Field ${field} updated to:`, this.formData[field]);
    }

    /**
     * @description Handles file upload completion
     * @param {Event} event - Upload finished event
     */
    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        
        // Extract ContentDocumentIds from uploaded files
        const fileIds = uploadedFiles.map(file => file.documentId);
        
        // Update formData with new object to trigger reactivity
        this.formData = {
            ...this.formData,
            fileIds: fileIds
        };

        console.log('Uploaded file IDs:', fileIds);

        // Show success message
        const fileNames = uploadedFiles.map(file => file.name).join(', ');
        this.showToast('Success', `Files uploaded: ${fileNames}`, 'success');
    }

    /**
     * @description Validates form before submission
     * @returns {Boolean} True if form is valid
     */
    validateForm() {
        // Get all required input fields
        const allValid = [
            ...this.template.querySelectorAll('lightning-input[required]'),
            ...this.template.querySelectorAll('lightning-textarea[required]'),
            ...this.template.querySelectorAll('lightning-combobox[required]')
        ].reduce((validSoFar, inputCmp) => {
            inputCmp.reportValidity();
            return validSoFar && inputCmp.checkValidity();
        }, true);

        if (!allValid) {
            this.showToast('Error', 'Please complete all required fields.', 'error');
            return false;
        }

        // Additional validation for date range
        if (this.formData.startDate && this.formData.endDate) {
            if (new Date(this.formData.startDate) > new Date(this.formData.endDate)) {
                this.showToast('Error', 'End Date must be after Start Date.', 'error');
                return false;
            }
        }

        return true;
    }

    /**
     * @description Handles form submission
     */
    async handleSubmit() {
        // Validate form
        if (!this.validateForm()) {
            return;
        }

        // Build a clean payload with allowed keys only
        const payload = {
            title: this.formData.title ?? '',
            description: this.formData.description ?? '',
            submitterName: this.formData.submitterName ?? '',
            email: this.formData.email ?? '',
            organization: this.formData.organization ?? '',
            taskCategory: this.formData.taskCategory ?? '',
            proposedBudget: this.formData.proposedBudget === '' ? null : this.formData.proposedBudget ?? null,
            startDate: this.formData.startDate || null,
            endDate: this.formData.endDate || null,
            fundingSources: Array.isArray(this.formData.fundingSources) ? this.formData.fundingSources : [],
            strategicAlignment: this.formData.strategicAlignment ?? '',
            fileIds: Array.isArray(this.formData.fileIds) ? this.formData.fileIds : []
        };

        // Convert to JSON
        let requestDataJson = '';
        try {
            requestDataJson = JSON.stringify(payload);
        } catch (e) {
            console.error('Failed to stringify payload', e);
            this.showToast('Submission Failed', 'Unable to prepare submission data. Please refresh and try again.', 'error', 'sticky');
            return;
        }

        // Guard against empty/blank JSON string
        if (!requestDataJson || requestDataJson.trim().length === 0) {
            this.showToast('Submission Failed', 'No data to submit. Please complete the form and try again.', 'error');
            return;
        }

        // Guard against unusually large payloads (defensive)
        if (requestDataJson.length > 100000) {
            this.showToast('Submission Failed', 'Submission is too large. Please reduce content or attachments and try again.', 'error', 'sticky');
            return;
        }

        // Set loading state
        this.isLoading = true;

        try {
            console.log('Form Data (sanitized):', payload);
            console.log('JSON String length:', requestDataJson.length);

            // Call Apex method
            const result = await submitResearchProposal({ requestDataJson });

            // Handle success
            if (result && result.success) {
                // Persist identifiers for an inline confirmation banner
                this.lastCreatedCaseNumber = result.caseNumber;
                this.lastCreatedCaseId = result.caseId;

                this.showToast(
                    'Success!',
                    `Your research proposal has been submitted successfully. Case Number: ${result.caseNumber}`,
                    'success',
                    'pester'
                );

                // Reset form only after confirmed success
                this.resetForm();

                // Optionally refresh page for Experience Cloud to ensure a clean state
                if (this.autoRefreshOnSuccess) {
                    // Give the toast a moment to render
                    setTimeout(() => {
                        try {
                            // Soft reload
                            window.location.reload();
                        } catch (e) {
                            // swallow
                        }
                    }, 1500);
                }
            } else {
                const serverMsg = result && result.message ? result.message : 'An error occurred during submission.';
                this.showToast('Error', serverMsg, 'error', 'sticky');
            }
        } catch (error) {
            // Handle error
            console.error('Error submitting proposal:', error);
            const errorMessage = error?.body?.message || error?.message || 'An unexpected error occurred.';
            this.showToast('Submission Failed', errorMessage, 'error', 'sticky');
        } finally {
            // Reset loading state
            this.isLoading = false;
        }
    }

    /**
     * @description Resets the form to initial state
     */
    resetForm() {
        // Reset formData
        this.formData = {
            title: '',
            description: '',
            submitterName: '',
            email: '',
            organization: '',
            taskCategory: '',
            proposedBudget: null,
            startDate: null,
            endDate: null,
            fundingSources: [],
            strategicAlignment: '',
            fileIds: []
        };

        // Reset all input fields in the template
        const inputFields = this.template.querySelectorAll(
            'lightning-input, lightning-textarea, lightning-combobox, lightning-dual-listbox'
        );
        if (inputFields) {
            inputFields.forEach(field => {
                field.value = field.name === 'fundingSources' ? [] : '';
            });
        }
    }

    /**
     * @description Shows a toast notification
     * @param {String} title - Toast title
     * @param {String} message - Toast message
     * @param {String} variant - Toast variant (success, error, warning, info)
     * @param {String} mode - Toast mode (dismissable, pester, sticky)
     */
    showToast(title, message, variant, mode = 'dismissable') {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: mode
        });
        this.dispatchEvent(event);
    }

    /** Optional inline confirmation getter */
    get hasConfirmation() {
        return !!this.lastCreatedCaseNumber;
    }
}