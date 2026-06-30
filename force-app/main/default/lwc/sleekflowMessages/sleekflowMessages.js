import { LightningElement, api } from 'lwc';
import getSleekflowMessages from '@salesforce/apex/SleekflowMessagesController.getSleekflowMessages';

export default class SleekflowMessages extends LightningElement {
    @api recordId;
    @api objectApiName;

    data;
    errorMessage;
    isLoading = false;

    connectedCallback() {
        this.loadMessages();
    }

    async handleRefresh() {
        await this.loadMessages();
    }

    async loadMessages() {
        this.isLoading = true;
        this.errorMessage = undefined;

        try {
            this.data = await getSleekflowMessages({
                recordId: this.recordId,
                objectApiName: this.objectApiName
            });
        } catch (error) {
            this.data = undefined;
            this.errorMessage = this.reduceError(error);
        } finally {
            this.isLoading = false;
        }
    }

    get contactInfo() {
        return this.data?.contactInfo;
    }

    get hasContactInfo() {
        return Boolean(this.contactInfo);
    }

    get contactOwnerName() {
        return this.contactInfo?.contactOwnerName;
    }

    get lastContactedFromCompany() {
        return this.contactInfo?.lastContactedFromCompany;
    }

    get lastContactedFromUser() {
        return this.contactInfo?.lastContactedFromUser;
    }

    get labels() {
        return this.contactInfo?.labels || [];
    }

    get hasLabels() {
        return this.labels.length > 0;
    }

    get conversationUrl() {
        return this.data?.conversationUrl;
    }

    get hasConversationUrl() {
        return Boolean(this.conversationUrl);
    }

    get messages() {
        return (this.data?.messages || []).map((message, index) => {
            const status = message.status || 'Unknown';
            return {
                ...message,
                key: `${index}-${message.fromName || 'unknown'}-${status}`,
                fromName: message.fromName || '-',
                messageContent: message.messageContent || '',
                status,
                statusClass: status === 'Received' ? 'status-received' : 'status-default'
            };
        });
    }

    get hasMessages() {
        return this.messages.length > 0;
    }

    get messageCount() {
        return this.messages.length;
    }

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((entry) => entry.message).join(', ');
        }

        if (error?.body?.message) {
            return error.body.message;
        }

        if (error?.message) {
            return error.message;
        }

        return 'Unable to load SleekFlow messages.';
    }
}
