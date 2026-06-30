@IsTest
private class SleekflowMessagesServiceTest {
    @IsTest
    static void returnsContactConversationAndMessages() {
        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('5551234', '[{"ContactOwnerName":"Alex Lee","LastContactedFromCompany":"2026-06-08T10:30:00Z","LastContactedFromUser":"2026-06-09T11:45:00Z","Labels":[{"name":"VIP"}]}]');
        mock.conversationBodiesByPhone.put('5551234', '[{"conversationId":"conv-1"}]');
        mock.messageBodiesByConversationId.put('conv-1', '[{"from":"Customer","messageContent":"Hello","status":"Received","isSentFromSleekflow":false},{"from":"Agent","messageContent":"Hi there","status":"Sent","isSentFromSleekflow":true}]');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response = SleekflowMessagesService.getMessagesForPhone('5551234');
        Test.stopTest();

        System.assertEquals('Alex Lee', response.contactInfo.contactOwnerName);
        System.assertEquals('2026-06-08T10:30:00Z', response.contactInfo.lastContactedFromCompany);
        System.assertEquals(new List<String>{ 'VIP' }, response.contactInfo.labels);
        System.assertEquals('conv-1', response.conversationId);
        System.assertEquals('https://app.sleekflow.io/en/inbox?conversationId=conv-1', response.conversationUrl);
        System.assertEquals(2, response.messages.size());
        System.assertEquals('Customer', response.messages[0].fromName);
        System.assertEquals('Received', response.messages[0].status);
        System.assertEquals(false, response.messages[0].isSentFromSleekflow);
    }

    @IsTest
    static void returnsEmptyMessagesWhenConversationIsNotFound() {
        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('5551234', '[]');
        mock.conversationBodiesByPhone.put('5551234', '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response = SleekflowMessagesService.getMessagesForPhone('5551234');
        Test.stopTest();

        System.assertEquals(null, response.contactInfo);
        System.assertEquals(null, response.conversationId);
        System.assertEquals(null, response.conversationUrl);
        System.assertEquals(0, response.messages.size());
    }

    @IsTest
    static void contactCanBeMissingWhileConversationLoads() {
        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('5551234', '[]');
        mock.conversationBodiesByPhone.put('5551234', '[{"conversationId":"conv-2"}]');
        mock.messageBodiesByConversationId.put('conv-2', '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response = SleekflowMessagesService.getMessagesForPhone('5551234');
        Test.stopTest();

        System.assertEquals(null, response.contactInfo);
        System.assertEquals('conv-2', response.conversationId);
        System.assertEquals(0, response.messages.size());
    }

    @IsTest
    static void supportsStringLabels() {
        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('5551234', '[{"labels":"VIP, Warm Lead"}]');
        mock.conversationBodiesByPhone.put('5551234', '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response = SleekflowMessagesService.getMessagesForPhone('5551234');
        Test.stopTest();

        System.assertEquals(new List<String>{ 'VIP', 'Warm Lead' }, response.contactInfo.labels);
    }

    @IsTest
    static void throwsWhenPhoneIsMissing() {
        try {
            SleekflowMessagesService.getMessagesForPhone(null);
            System.assert(false, 'Expected missing phone to throw.');
        } catch (SleekflowMessagesService.IntegrationException ex) {
            System.assert(ex.getMessage().contains('No phone number'));
        }
    }

    @IsTest
    static void throwsWhenConversationApiFails() {
        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('5551234', '[]');
        mock.conversationStatusCode = 503;
        Test.setMock(HttpCalloutMock.class, mock);

        try {
            Test.startTest();
            SleekflowMessagesService.getMessagesForPhone('5551234');
            Test.stopTest();
            System.assert(false, 'Expected conversation API failure to throw.');
        } catch (SleekflowMessagesService.IntegrationException ex) {
            System.assert(ex.getMessage().contains('SleekFlow conversations API error: 503'));
        }
    }

    @IsTest
    static void throwsWhenMessagesApiFails() {
        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('5551234', '[]');
        mock.conversationBodiesByPhone.put('5551234', '[{"conversationId":"conv-3"}]');
        mock.messageStatusCode = 500;
        Test.setMock(HttpCalloutMock.class, mock);

        try {
            Test.startTest();
            SleekflowMessagesService.getMessagesForPhone('5551234');
            Test.stopTest();
            System.assert(false, 'Expected messages API failure to throw.');
        } catch (SleekflowMessagesService.IntegrationException ex) {
            System.assert(ex.getMessage().contains('SleekFlow messages API error: 500'));
        }
    }

    @IsTest
    static void triesGenericPhoneVariantsInOrder() {
        System.assertEquals(
            new List<String>{ '(555) 123-4567', '5551234567', '+5551234567' },
            SleekflowMessagesService.phoneVariants('(555) 123-4567')
        );

        SleekflowMock mock = new SleekflowMock();
        mock.contactBodiesByPhone.put('(555) 123-4567', '[]');
        mock.contactBodiesByPhone.put('5551234567', '[]');
        mock.contactBodiesByPhone.put('+5551234567', '[{"ContactOwnerName":"Variant Match"}]');
        mock.conversationBodiesByPhone.put('(555) 123-4567', '[]');
        mock.conversationBodiesByPhone.put('5551234567', '[{"conversationId":"digits-match"}]');
        mock.messageBodiesByConversationId.put('digits-match', '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        SleekflowMessagesService.SleekflowResponse response = SleekflowMessagesService.getMessagesForPhone('(555) 123-4567');
        Test.stopTest();

        System.assertEquals('Variant Match', response.contactInfo.contactOwnerName);
        System.assertEquals('digits-match', response.conversationId);
        System.assertEquals('(555) 123-4567', mock.contactPhones[0]);
        System.assertEquals('5551234567', mock.contactPhones[1]);
        System.assertEquals('+5551234567', mock.contactPhones[2]);
        System.assertEquals('(555) 123-4567', mock.conversationPhones[0]);
        System.assertEquals('5551234567', mock.conversationPhones[1]);
    }

    private class SleekflowMock implements HttpCalloutMock {
        Map<String, String> contactBodiesByPhone = new Map<String, String>();
        Map<String, String> conversationBodiesByPhone = new Map<String, String>();
        Map<String, String> messageBodiesByConversationId = new Map<String, String>();
        List<String> contactPhones = new List<String>();
        List<String> conversationPhones = new List<String>();
        Integer conversationStatusCode = 200;
        Integer messageStatusCode = 200;

        public HttpResponse respond(HttpRequest request) {
            String endpoint = request.getEndpoint();
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setStatusCode(200);

            if (endpoint.contains('/contact?')) {
                String phone = extractQueryParam(endpoint, 'phoneNumber');
                contactPhones.add(phone);
                response.setBody(contactBodiesByPhone.containsKey(phone) ? contactBodiesByPhone.get(phone) : '[]');
                return response;
            }

            if (endpoint.contains('/conversation/all?')) {
                String phone = extractQueryParam(endpoint, 'phoneNumber');
                conversationPhones.add(phone);
                response.setStatusCode(conversationStatusCode);
                response.setBody(conversationBodiesByPhone.containsKey(phone) ? conversationBodiesByPhone.get(phone) : '[]');
                return response;
            }

            if (endpoint.contains('/conversation/message/')) {
                String conversationId = endpoint.substringAfter('/conversation/message/').substringBefore('?');
                response.setStatusCode(messageStatusCode);
                response.setBody(messageBodiesByConversationId.containsKey(conversationId) ? messageBodiesByConversationId.get(conversationId) : '[]');
                return response;
            }

            response.setStatusCode(404);
            response.setBody('[]');
            return response;
        }

        private String extractQueryParam(String endpoint, String paramName) {
            String marker = paramName + '=';
            if (!endpoint.contains(marker)) {
                return null;
            }

            String value = endpoint.substringAfter(marker).substringBefore('&');
            return EncodingUtil.urlDecode(value, 'UTF-8');
        }
    }
}
