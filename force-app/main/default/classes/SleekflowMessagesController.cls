public with sharing class SleekflowMessagesController {
    @AuraEnabled
    public static SleekflowMessagesService.SleekflowResponse getSleekflowMessages(Id recordId, String objectApiName) {
        String debugId = createDebugId();
        try {
            if (recordId == null) {
                throw new SleekflowMessagesService.IntegrationException('Record Id is required.');
            }

            String phoneNumber = getPrimaryPhone(recordId, objectApiName);
            return SleekflowMessagesService.getMessagesForPhone(phoneNumber);
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'SleekFlow messages error ' + debugId + ': ' + ex.getMessage());
            AuraHandledException handled = new AuraHandledException(
                'Unable to load SleekFlow messages. Reference: ' + debugId
            );
            handled.setMessage('Unable to load SleekFlow messages. Reference: ' + debugId);
            throw handled;
        }
    }

    private static String getPrimaryPhone(Id recordId, String objectApiName) {
        if (objectApiName == 'Contact') {
            if (!Schema.sObjectType.Contact.fields.Phone.isAccessible()) {
                throw new SleekflowMessagesService.IntegrationException('Current user cannot read Contact.Phone.');
            }

            Contact contactRecord = [
                SELECT Phone
                FROM Contact
                WHERE Id = :recordId
                LIMIT 1
            ];
            if (String.isBlank(contactRecord.Phone)) {
                throw new SleekflowMessagesService.IntegrationException('No phone number found on this contact.');
            }
            return contactRecord.Phone;
        }

        if (objectApiName == 'Lead') {
            if (!Schema.sObjectType.Lead.fields.Phone.isAccessible()) {
                throw new SleekflowMessagesService.IntegrationException('Current user cannot read Lead.Phone.');
            }

            Lead leadRecord = [
                SELECT Phone
                FROM Lead
                WHERE Id = :recordId
                LIMIT 1
            ];
            if (String.isBlank(leadRecord.Phone)) {
                throw new SleekflowMessagesService.IntegrationException('No phone number found on this lead.');
            }
            return leadRecord.Phone;
        }

        throw new SleekflowMessagesService.IntegrationException('SleekFlow messages only supports Lead and Contact records.');
    }

    private static String createDebugId() {
        return 'SF-' + String.valueOf(DateTime.now().getTime());
    }
}
