@IsTest
private class SleekflowMessagesControllerTest {
    @IsTest
    static void loadsContactMessagesFromPrimaryPhone() {
        Contact contactRecord = new Contact(LastName = 'Customer', Phone = '5551234');
        insert contactRecord;

        Test.setMock(HttpCalloutMock.class, new ControllerMock());

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response =
            SleekflowMessagesController.getSleekflowMessages(contactRecord.Id, 'Contact');
        Test.stopTest();

        System.assertEquals('conv-contact', response.conversationId);
        System.assertEquals(1, response.messages.size());
    }

    @IsTest
    static void loadsLeadMessagesFromPrimaryPhone() {
        Lead leadRecord = new Lead(LastName = 'Prospect', Company = 'Acme', Phone = '5559876');
        insert leadRecord;

        Test.setMock(HttpCalloutMock.class, new ControllerMock());

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response =
            SleekflowMessagesController.getSleekflowMessages(leadRecord.Id, 'Lead');
        Test.stopTest();

        System.assertEquals('conv-lead', response.conversationId);
        System.assertEquals(1, response.messages.size());
    }

    @IsTest
    static void returnsFriendlyErrorForMissingPhone() {
        Contact contactRecord = new Contact(LastName = 'No Phone');
        insert contactRecord;

        try {
            Test.startTest();
            SleekflowMessagesController.getSleekflowMessages(contactRecord.Id, 'Contact');
            Test.stopTest();
            System.assert(false, 'Expected missing phone to be wrapped in a friendly error.');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Unable to load SleekFlow messages. Reference: SF-'));
        }
    }

    @IsTest
    static void returnsFriendlyErrorForUnsupportedObject() {
        Account accountRecord = new Account(Name = 'Unsupported');
        insert accountRecord;

        try {
            Test.startTest();
            SleekflowMessagesController.getSleekflowMessages(accountRecord.Id, 'Account');
            Test.stopTest();
            System.assert(false, 'Expected unsupported object to be wrapped in a friendly error.');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Unable to load SleekFlow messages. Reference: SF-'));
        }
    }

    private class ControllerMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            String endpoint = request.getEndpoint();
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setStatusCode(200);

            if (endpoint.contains('/contact?')) {
                response.setBody('[{"ContactOwnerName":"Owner"}]');
                return response;
            }

            if (endpoint.contains('/conversation/all?')) {
                String phone = EncodingUtil.urlDecode(endpoint.substringAfter('phoneNumber='), 'UTF-8');
                response.setBody(phone == '5559876' ? '[{"conversationId":"conv-lead"}]' : '[{"conversationId":"conv-contact"}]');
                return response;
            }

            if (endpoint.contains('/conversation/message/')) {
                response.setBody('[{"from":"Customer","messageContent":"Hello","status":"Received","isSentFromSleekflow":false}]');
                return response;
            }

            response.setStatusCode(404);
            response.setBody('[]');
            return response;
        }
    }
}
