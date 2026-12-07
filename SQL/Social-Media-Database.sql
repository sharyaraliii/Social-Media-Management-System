USE master;
IF DB_ID('SocialMediaDB') IS NULL
    CREATE DATABASE SocialMediaDB;
USE SocialMediaDB;
-- Drop in reverse dependency order so the script can be re-run safely
DROP TABLE IF EXISTS Chat_Notif;
DROP TABLE IF EXISTS Follow_Notif;
DROP TABLE IF EXISTS Reaction_Notif;
DROP TABLE IF EXISTS Comment_Notif;
DROP TABLE IF EXISTS Notification;
DROP TABLE IF EXISTS Chat;
DROP TABLE IF EXISTS Follower;
DROP TABLE IF EXISTS Reaction;
DROP TABLE IF EXISTS Comment;
DROP TABLE IF EXISTS Interaction;
DROP TABLE IF EXISTS Story;
DROP TABLE IF EXISTS Post;
DROP TABLE IF EXISTS Content;
DROP TABLE IF EXISTS Profile;
DROP TABLE IF EXISTS Users;

--Tables creation

-- For USER
CREATE TABLE Users (
    UserID     INT           NOT NULL,
    Username   VARCHAR(30)   NOT NULL,
    Email      VARCHAR(50)   NOT NULL,
    JoinDate   DATE          NOT NULL,
    CONSTRAINT PK_Users          PRIMARY KEY (UserID),
    CONSTRAINT UQ_Users_Username UNIQUE (Username),
    CONSTRAINT UQ_Users_Email    UNIQUE (Email),
    CONSTRAINT CK_Users_Email    CHECK (Email LIKE '%_@_%._%')
);
-- For Profile
CREATE TABLE Profile (
    ProfileID      INT           NOT NULL,
    UserID         INT           NOT NULL,
    DisplayName    VARCHAR(50)  NOT NULL,
    Bio            VARCHAR(100) NULL,
    ProfilePicture VARCHAR(255) NULL,
    CONSTRAINT PK_Profile       PRIMARY KEY (ProfileID),
    CONSTRAINT UQ_Profile_User  UNIQUE (UserID),
    CONSTRAINT FK_Profile_Users FOREIGN KEY (UserID) REFERENCES Users (UserID)
);

-- CONTENT
CREATE TABLE Content (
    ContentID   INT           NOT NULL,
    UserID      INT           NOT NULL,
    Caption     VARCHAR(200)  NULL,
    CreatedAt   SmallDateTime  NOT NULL,
    ContentType VARCHAR(5)    NOT NULL,
    CONSTRAINT PK_Content      PRIMARY KEY (ContentID),
    CONSTRAINT FK_Content_Users FOREIGN KEY (UserID) REFERENCES Users (UserID),
    CONSTRAINT CK_Content_Type CHECK (ContentType IN ('POST', 'STORY'))
);

-- POST
CREATE TABLE Post (
    ContentID  INT         NOT NULL,
    Visibility VARCHAR(9) NOT NULL,
    CONSTRAINT PK_Post            PRIMARY KEY (ContentID),
    CONSTRAINT FK_Post_Content    FOREIGN KEY (ContentID) REFERENCES Content (ContentID),
    CONSTRAINT CK_Post_Visibility CHECK (Visibility IN ('Public', 'Followers', 'Private'))
);


-- STORY (subtype of CONTENT)
CREATE TABLE Story (
    ContentID INT               NOT NULL,
    ExpiresAt SmallDateTime     NOT NULL,
    CONSTRAINT PK_Story         PRIMARY KEY (ContentID),
    CONSTRAINT FK_Story_Content FOREIGN KEY (ContentID) REFERENCES Content (ContentID)
);
-- INTERACTION
CREATE TABLE Interaction (
    InteractionID   INT           NOT NULL,
    UserID          INT           NOT NULL,
    PostID          INT           NOT NULL,
    CreatedAt       SmallDateTime NOT NULL,
    InteractionType VARCHAR(8)    NOT NULL,      -- discriminator: COMMENT or REACTION
    CONSTRAINT PK_Interaction       PRIMARY KEY (InteractionID),
    CONSTRAINT FK_Interaction_Users FOREIGN KEY (UserID) REFERENCES Users (UserID),
    CONSTRAINT FK_Interaction_Post  FOREIGN KEY (PostID) REFERENCES Post (ContentID),
    CONSTRAINT CK_Interaction_Type  CHECK (InteractionType IN ('COMMENT', 'REACTION'))
);

-- COMMENT 
CREATE TABLE Comment (
    InteractionID   INT                 NOT NULL,
    CommentText     VARCHAR(200)       NOT NULL,
    ParentCommentID INT                 NULL,         -- NULL = top-level comment
    CONSTRAINT PK_Comment             PRIMARY KEY (InteractionID),
    CONSTRAINT FK_Comment_Interaction FOREIGN KEY (InteractionID)   REFERENCES Interaction (InteractionID),
    CONSTRAINT FK_Comment_Parent      FOREIGN KEY (ParentCommentID) REFERENCES Comment (InteractionID),
    CONSTRAINT CK_Comment_NotSelf     CHECK (ParentCommentID <> InteractionID)
);
-- REACTION
CREATE TABLE Reaction (
    InteractionID INT         NOT NULL,
    ReactionType  VARCHAR(5)  NOT NULL,
    CONSTRAINT PK_Reaction             PRIMARY KEY (InteractionID),
    CONSTRAINT FK_Reaction_Interaction FOREIGN KEY (InteractionID) REFERENCES Interaction (InteractionID),
    CONSTRAINT CK_Reaction_Type        CHECK (ReactionType IN ('Like','Laugh', 'sad'))
);
-- FOLLOWER
CREATE TABLE Follower (
    FollowerUserID INT          NOT NULL,
    FollowedUserID INT          NOT NULL,
    FollowedAt     SmallDateTime NOT NULL,
    CONSTRAINT PK_Follower          PRIMARY KEY (FollowerUserID, FollowedUserID),--composite Key
    CONSTRAINT FK_Follower_Follower FOREIGN KEY (FollowerUserID) REFERENCES Users (UserID),
    CONSTRAINT FK_Follower_Followed FOREIGN KEY (FollowedUserID) REFERENCES Users (UserID),
    CONSTRAINT CK_Follower_NotSelf  CHECK (FollowerUserID <> FollowedUserID)
);
-- CHAT
CREATE TABLE Chat (
    ChatID      INT           NOT NULL,
    SenderID    INT           NOT NULL,
    ReceiverID  INT           NOT NULL,
    MessageText VARCHAR(500)  NOT NULL,
    SentAt      SmallDateTime NOT NULL,
    CONSTRAINT PK_Chat          PRIMARY KEY (ChatID),
    CONSTRAINT FK_Chat_Sender   FOREIGN KEY (SenderID)   REFERENCES Users (UserID),
    CONSTRAINT FK_Chat_Receiver FOREIGN KEY (ReceiverID) REFERENCES Users (UserID),
    CONSTRAINT CK_Chat_NotSelf  CHECK (SenderID <> ReceiverID)
);
-- NOTIFICATION
CREATE TABLE Notification (
    NotificationID   INT           NOT NULL,
    RecipientID      INT           NOT NULL,
    NotificationText VARCHAR(100) NOT NULL,
    CreatedAt        SmallDateTime  NOT NULL,
    IsRead           BIT           NOT NULL CONSTRAINT DF_Notification_IsRead DEFAULT 0,
    /*can write without Null and constraint but in that case Null 
    value will be stored if left empty*/
    NotificationType VARCHAR(10)   NOT NULL,
    CONSTRAINT PK_Notification        PRIMARY KEY (NotificationID),
    CONSTRAINT FK_Notification_Users  FOREIGN KEY (RecipientID) REFERENCES Users (UserID),
    CONSTRAINT CK_Notification_Type   CHECK (NotificationType IN ('COMMENT', 'REACTION', 'FOLLOW', 'CHAT'))
);

-- Notification subtypes : "triggers" (source 1..1 : 0..1 notification) -> UNIQUE source = at most ONE notification per source
CREATE TABLE Comment_Notif (
    NotificationID INT NOT NULL,
    CommentID      INT NOT NULL,
    CONSTRAINT PK_CommentNotif              PRIMARY KEY (NotificationID),
    CONSTRAINT FK_CommentNotif_Notification FOREIGN KEY (NotificationID) REFERENCES Notification (NotificationID),
    CONSTRAINT FK_CommentNotif_Comment      FOREIGN KEY (CommentID)      REFERENCES Comment (InteractionID),
    CONSTRAINT UQ_CommentNotif_Comment      UNIQUE (CommentID)
);

CREATE TABLE Reaction_Notif (
    NotificationID INT NOT NULL,
    ReactionID     INT NOT NULL,
    CONSTRAINT PK_ReactionNotif              PRIMARY KEY (NotificationID),
    CONSTRAINT FK_ReactionNotif_Notification FOREIGN KEY (NotificationID) REFERENCES Notification (NotificationID),
    CONSTRAINT FK_ReactionNotif_Reaction     FOREIGN KEY (ReactionID)     REFERENCES Reaction (InteractionID),
    CONSTRAINT UQ_ReactionNotif_Reaction     UNIQUE (ReactionID)
);

CREATE TABLE Follow_Notif (
    NotificationID INT NOT NULL,
    FollowerUserID INT NOT NULL,
    FollowedUserID INT NOT NULL,
    CONSTRAINT PK_FollowNotif              PRIMARY KEY (NotificationID),
    CONSTRAINT FK_FollowNotif_Notification FOREIGN KEY (NotificationID) REFERENCES Notification (NotificationID),
    CONSTRAINT FK_FollowNotif_Follower     FOREIGN KEY (FollowerUserID, FollowedUserID)
                                           REFERENCES Follower (FollowerUserID, FollowedUserID),
    CONSTRAINT UQ_FollowNotif_Follow       UNIQUE (FollowerUserID, FollowedUserID)
);

CREATE TABLE Chat_Notif (
    NotificationID INT NOT NULL,
    ChatID         INT NOT NULL,
    CONSTRAINT PK_ChatNotif              PRIMARY KEY (NotificationID),
    CONSTRAINT FK_ChatNotif_Notification FOREIGN KEY (NotificationID) REFERENCES Notification (NotificationID),
    CONSTRAINT FK_ChatNotif_Chat         FOREIGN KEY (ChatID)         REFERENCES Chat (ChatID),
    CONSTRAINT UQ_ChatNotif_Chat         UNIQUE (ChatID)
);
GO
--DATA INSERTION
-- Users (10)
INSERT INTO Users (UserID, Username, Email, JoinDate) VALUES
    (1, 'ali_hassan'   , 'ali_hassan@gmail.com'   , '2025-03-14'),
    (2, 'sara_khan'    , 'sara_khan@gmail.com'    , '2025-03-21'),
    (3, 'hamza_malik'  , 'hamza_malik@gmail.com'  , '2025-04-02'),
    (4, 'ayesha_noor'  , 'ayesha_noor@gmail.com'  , '2025-04-18'),
    (5, 'usman_tariq'  , 'usman_tariq@gmail.com'  , '2025-05-05'),
    (6, 'fatima_zahra' , 'fatima_zahra@gmail.com' , '2025-05-27'),
    (7, 'bilal_ahmed'  , 'bilal_ahmed@gmail.com'  , '2025-06-09'),
    (8, 'hira_shah'    , 'hira_shah@gmail.com'    , '2025-06-30'),
    (9, 'zain_abbas'   , 'zain_abbas@gmail.com'   , '2025-07-15'),
    (10,'maryam_iqbal' , 'maryam_iqbal@gmail.com' , '2025-08-03');

-- Profile (10) : exactly one profile per user
INSERT INTO Profile (ProfileID, UserID, DisplayName, Bio, ProfilePicture) VALUES
    (1, 1, 'Ali Hassan'  , 'Software engineer by day, gamer by night'      , 'profiles/ali_hassan.jpg'),
    (2, 2, 'Sara Khan'   , 'Photographer chasing sunsets around Islamabad' , 'profiles/sara_khan.jpg'),
    (3, 3, 'Hamza Malik' , 'Cricket fan and part-time food blogger'        , 'profiles/hamza_malik.jpg'),
    (4, 4, 'Ayesha Noor' , 'Book lover. Tea addict. Aspiring writer'       , 'profiles/ayesha_noor.jpg'),
    (5, 5, 'Usman Tariq' , 'Fitness coach helping you stay consistent'     , 'profiles/usman_tariq.jpg'),
    (6, 6, 'Fatima Zahra', 'Digital artist and coffee enthusiast'          , 'profiles/fatima_zahra.jpg'),
    (7, 7, 'Bilal Ahmed' , 'Traveler exploring northern Pakistan'          , 'profiles/bilal_ahmed.jpg'),
    (8, 8, 'Hira Shah'   , 'Fashion student with a love for thrifting'     , 'profiles/hira_shah.jpg'),
    (9, 9, 'Zain Abbas'  , 'Football, music and late night drives'         , 'profiles/zain_abbas.jpg'),
    (10, 10,'Maryam Ali' , 'Med student surviving on chai'                 , 'profiles/maryam_iqbal.jpg');

-- Content (25) = 15 posts, 10 stories
INSERT INTO Content (ContentID, UserID, Caption, CreatedAt, ContentType) VALUES
    (1, 1, 'Finally shipped my first mobile app today'       , '2026-09-05 04:15:00' , 'POST'),
    (2, 2, 'Golden hour at Margalla Hills never disappoints' , '2026-09-08 00:53:00' , 'POST'),
    (3, 3, 'Match day vibes! Who is watching tonight?'       , '2026-09-11 06:46:00' , 'POST'),
    (4, 4, 'Started a new novel and I cannot put it down'    , '2026-09-13 00:53:00' , 'POST'),
    (5, 5, 'Day 30 of my fitness challenge completed'        , '2026-09-16 03:31:00' , 'POST'),
    (6, 6, 'New digital artwork inspired by monsoon evenings', '2026-09-19 02:53:00' , 'POST'),
    (7, 7, 'Hunza valley in autumn is pure magic'            , '2026-09-22 03:31:00' , 'POST'),
    (8, 8, 'Thrift haul of the week, found some real gems'   , '2026-09-24 23:24:00' , 'POST'),
    (9, 9, 'Late night drive with the perfect playlist'      , '2026-09-28 00:46:00' , 'POST'),
    (10, 10, 'Exam season survival kit: chai and notes'      , '2026-09-30 03:46:00' , 'POST'),
    (11, 1, 'Coffee, code and a very stubborn bug'           , '2026-11-08 02:38:00' , 'POST'),
    (12, 3, 'Street food tour of Islamabad part one'         , '2026-11-11 08:23:00' , 'POST'),
    (13, 5, 'Healthy meal prep ideas for busy students'      , '2026-11-14 08:38:00' , 'POST'),
    (14, 7, 'Sunrise at Fairy Meadows, worth every step'     , '2026-11-15 22:31:00' , 'POST'),
    (15, 9, 'Our team won the inter-university tournament'   , '2026-11-18 09:46:00' , 'POST'),
    (16, 2, 'Morning walk in the park'                       ,'2026-11-24 16:55:00'  , 'STORY'),
    (17, 4, 'Reading corner for today'                       , '2026-11-24 23:20:00' , 'STORY'),
    (18, 6, 'Sketch in progress'                             , '2026-11-25 10:00:00' , 'STORY'),
    (19, 8, 'Outfit of the day'                              , '2026-11-25 19:00:00' , 'STORY'),
    (20, 10,'Library grind continues'                        , '2026-11-26 04:40:00' , 'STORY'),
    (21, 1, 'Coding marathon begins'                         , '2026-11-28 12:55:00' , 'STORY'),
    (22, 3, 'Chai break with friends'                        , '2026-11-28 20:00:00' , 'STORY'),
    (23, 5, 'Morning workout done'                           , '2026-11-29 02:55:00' , 'STORY'),
    (24, 7, 'On the road again'                              , '2026-11-29 13:50:00' , 'STORY'),
    (25, 9, 'Practice session at the ground'                 , '2026-11-29 20:45:00' , 'STORY');

-- Post (15)
INSERT INTO Post (ContentID, Visibility) VALUES
    (1, 'Public'),
    (2, 'Public'),
    (3, 'Followers'),
    (4, 'Public'),
    (5, 'Public'),
    (6, 'Followers'),
    (7, 'Public'),
    (8, 'Followers'),
    (9, 'Followers'),
    (10, 'Public'),
    (11, 'Followers'),
    (12, 'Public'),
    (13, 'Private'),
    (14, 'Followers'),
    (15, 'Private');

-- Story (10)
INSERT INTO Story (ContentID, ExpiresAt) VALUES
    (16, '2026-11-25 16:55:00'),
    (17, '2026-11-25 23:20:00'),
    (18, '2026-11-26 10:00:00'),
    (19, '2026-11-26 19:00:00'),
    (20, '2026-11-27 04:40:00'),
    (21, '2026-11-29 12:55:00'),
    (22, '2026-11-29 20:00:00'),
    (23, '2026-11-30 02:55:00'),
    (24, '2026-11-30 13:50:00'),
    (25, '2026-11-30 20:45:00');

-- Interaction (20) 10 comments,10 reactions
INSERT INTO Interaction (InteractionID, UserID, PostID, CreatedAt, InteractionType) VALUES
    (1  , 5 , 1  , '2026-09-05 21:45:00' , 'COMMENT'),
    (2  , 8 , 4  , '2026-09-13 23:22:00' , 'COMMENT'),
    (3  , 2 , 7  , '2026-09-22 17:14:00' , 'COMMENT'),
    (4  , 4 , 11 , '2026-11-08 19:18:00' , 'COMMENT'),
    (5  , 10, 12 , '2026-11-11 16:29:00' , 'COMMENT'),
    (6  , 6 , 12 , '2026-11-11 21:49:00' , 'COMMENT'),
    (7  , 2 , 14 , '2026-11-16 18:43:00' , 'COMMENT'),
    (8  , 1 , 1  , '2026-09-06 14:10:00' , 'COMMENT'),
    (9  , 3 , 12 , '2026-11-12 11:41:00' , 'COMMENT'),
    (10 , 7 , 14 , '2026-11-17 15:45:00' , 'COMMENT'),
    (11 , 5 , 1  , '2026-09-05 20:34:00' , 'REACTION'),
    (12 , 3 , 2  , '2026-09-08 10:53:00' , 'REACTION'),
    (13 , 9 , 4  , '2026-09-14 14:54:00' , 'REACTION'),
    (14 , 7 , 5  , '2026-09-17 22:39:00' , 'REACTION'),
    (15 , 2 , 7  , '2026-09-24 00:43:00' , 'REACTION'),
    (16 , 8 , 10 , '2026-10-01 14:01:00' , 'REACTION'),
    (17 , 6 , 11 , '2026-11-08 02:52:00' , 'REACTION'),
    (18 , 4 , 12 , '2026-11-12 03:34:00' , 'REACTION'),
    (19 , 10, 14 , '2026-11-16 00:32:00' , 'REACTION'),
    (20 , 2 , 15 , '2026-11-19 19:47:00' , 'REACTION');

-- Comment (10) : parents are inserted before their replies
INSERT INTO Comment (InteractionID, CommentText, ParentCommentID) VALUES
    (1, 'Great work, keep it up!'  , NULL),
    (2, 'This looks amazing!'      , NULL),
    (3, 'Where was this taken?'    , NULL),
    (4, ' well deserved!'          , NULL),
    (5, 'Love this so much'        , NULL),
    (6, 'Absolutely stunning'      , NULL),
    (7, 'thank you for sharing'    , NULL),
    (8, 'Thank you so much!'       ,   1),
    (9, 'Glad you liked it'        ,   5),
    (10,'Appreciate the support'   , 7);

-- Reaction (10)
INSERT INTO Reaction (InteractionID, ReactionType) VALUES
    (11 , 'Like'),
    (12 , 'Laugh'),
    (13 , 'sad'),
    (14 , 'Like'),
    (15 , 'Like'),
    (16 , 'Laugh'),
    (17 , 'sad'),
    (18 , 'sad'),
    (19 , 'Laugh'),
    (20 , 'sad');

-- Follower (20)
INSERT INTO Follower (FollowerUserID, FollowedUserID, FollowedAt) VALUES
    (1, 4  , '2025-10-12 13:32:00'),
    (2, 1  , '2026-04-23 12:21:00'),
    (2, 9  , '2025-12-27 10:05:00'),
    (3, 2  , '2026-10-19 15:34:00'),
    (3, 4  , '2026-08-12 13:14:00'),
    (4, 1  , '2025-11-01 09:05:00'),
    (5, 2  , '2025-11-26 21:38:00'),
    (5, 4  , '2026-11-08 09:06:00'),
    (5, 10 , '2026-10-07 13:47:00'),
    (6, 1  , '2026-04-29 09:06:00'),
    (6, 7  , '2026-09-25 09:58:00'),
    (7, 4  , '2025-09-27 15:28:00'),
    (7, 6  , '2025-10-12 18:59:00'),
    (8, 1  , '2025-08-27 19:48:00'),
    (8, 3  , '2026-03-11 14:36:00'),
    (9, 4  , '2026-03-14 19:47:00'),
    (9, 6  , '2025-09-24 19:00:00'),
    (10, 2 , '2025-08-21 08:31:00'),
    (10, 5 , '2026-06-23 08:47:00'),
    (10, 6 , '2026-02-03 20:07:00');

-- Chat (15)
INSERT INTO Chat (ChatID, SenderID, ReceiverID, MessageText, SentAt) VALUES
    (1 , 1 , 2 , 'Hey Sara, loved your sunset photos!'     , '2026-10-02 18:05:00'),
    (2 , 2 , 1 , 'Thanks Ali! Margalla never gets old'     , '2026-10-02 18:12:00'),
    (3 , 3 , 9 , 'Are you coming to the match tonight?'    , '2026-10-05 16:30:00'),
    (4 , 9 , 3 , 'Yes, save me a seat'                     , '2026-10-05 16:41:00'),
    (5 , 4 , 10, 'Revision session at the library?'        , '2026-10-08 09:30:00'),
    (6 , 10, 4 , 'Yes, see you at ten'                     , '2026-10-08 09:41:00'),
    (7 , 6 , 8 , 'Can you review my new poster design?'    , '2026-10-12 11:20:00'),
    (8 , 8 , 6 , 'Send it over, happy to help'             , '2026-10-12 11:35:00'),
    (9 , 7 , 5 , 'Planning a trip to Skardu next month'    , '2026-10-14 19:45:00'),
    (10, 5 , 7 , 'Count me in, I will bring the tent'      , '2026-10-14 20:02:00'),
    (11, 10, 1 , 'Could you help me edit my travel vlog?'  , '2026-11-03 10:00:00'),
    (12, 1 , 10, 'Of course, share the footage'            , '2026-11-03 10:15:00'),
    (13, 2 , 4 , 'Book cover photoshoot this weekend?'     , '2026-11-08 16:00:00'),
    (14, 4, 2,   'Yes please, I am free on Sunday'         , '2026-11-08 16:20:00'),
    (15, 9, 7,   'Practice session tomorrow at the ground?', '2026-11-12 18:30:00');

-- Notification (40) = 10 comment,10 reaction,10 follow,10 chat
INSERT INTO Notification (NotificationID, RecipientID, NotificationText, CreatedAt, IsRead, NotificationType) VALUES
    (1 , 1 , 'usman_tariq commented on your post'          , '2026-09-05 21:48:40' , 0, 'COMMENT'),
    (2 , 4 , 'hira_shah commented on your post'            , '2026-09-13 23:23:40' , 1, 'COMMENT'),
    (3 , 7 , 'sara_khan commented on your post'            , '2026-09-22 17:15:10' , 1, 'COMMENT'),
    (4 , 1 , 'ayesha_noor commented on your post'          , '2026-11-08 19:21:00' , 0, 'COMMENT'),
    (5 , 3 , 'maryam_iqbal commented on your post'         , '2026-11-11 16:30:40' , 1, 'COMMENT'),
    (6 , 3 , 'fatima_zahra commented on your post'         , '2026-11-11 21:52:40' , 1, 'COMMENT'),
    (7 , 7 , 'sara_khan commented on your post'            , '2026-11-16 18:44:00' , 0, 'COMMENT'),
    (8 , 5 , 'ali_hassan replied to your comment'          , '2026-09-06 14:14:10' , 0, 'COMMENT'),
    (9 , 10, 'hamza_malik replied to your comment'         , '2026-11-12 11:42:00' , 1, 'COMMENT'),
    (10, 2 , 'bilal_ahmed replied to your comment'         , '2026-11-17 15:47:00' , 1, 'COMMENT'),
    (11, 1 , 'usman_tariq reacted to your post with Like'  , '2026-09-05 20:38:00' , 0, 'REACTION'),
    (12, 2 , 'hamza_malik reacted to your post with Love'  , '2026-09-08 10:57:40' , 1, 'REACTION'),
    (13, 4 , 'zain_abbas reacted to your post with Love'   , '2026-09-14 14:55:10' , 1, 'REACTION'),
    (14, 5 , 'bilal_ahmed reacted to your post with Haha'  , '2026-09-17 22:41:25' , 0, 'REACTION'),
    (15, 7 , 'sara_khan reacted to your post with Wow'     , '2026-09-24 00:45:00' , 1, 'REACTION'),
    (16, 10, 'hira_shah reacted to your post with Like'    , '2026-10-01 14:03:10' , 1, 'REACTION'),
    (17, 1 , 'fatima_zahra reacted to your post with Sad'  , '2026-11-08 02:54:00' , 0, 'REACTION'),
    (18, 3 , 'ayesha_noor reacted to your post with Angry' , '2026-11-12 03:35:10' , 0, 'REACTION'),
    (19, 7 , 'maryam_iqbal reacted to your post with Like' , '2026-11-16 00:36:40' , 1, 'REACTION'),
    (20, 9 , 'sara_khan reacted to your post with Haha'    , '2026-11-19 19:51:25' , 1, 'REACTION'),
    (21, 4 , 'ali_hassan started following you'            , '2025-10-12 13:33:40' , 0, 'FOLLOW'),
    (22, 9 , 'sara_khan started following you'             , '2025-12-27 10:09:25' , 1, 'FOLLOW'),
    (23, 4 , 'hamza_malik started following you'           , '2026-08-12 13:17:25' , 1, 'FOLLOW'),
    (24, 2 , 'usman_tariq started following you'           , '2025-11-26 21:42:10' , 0, 'FOLLOW'),
    (25, 10, 'usman_tariq started following you'           , '2026-10-07 13:48:40' , 1, 'FOLLOW'),
    (26, 7 , 'fatima_zahra started following you'          , '2026-09-25 09:59:00' , 1, 'FOLLOW'),
    (27, 6 , 'bilal_ahmed started following you'           , '2025-10-12 19:00:10' , 0, 'FOLLOW'),
    (28, 3 , 'hira_shah started following you'             , '2026-03-11 14:37:00' , 0, 'FOLLOW'),
    (29, 6 , 'zain_abbas started following you'            , '2025-09-24 19:01:10' , 1, 'FOLLOW'),
    (30, 5 , 'maryam_iqbal started following you'          , '2026-06-23 08:48:40' , 1, 'FOLLOW'),
    (31, 2 , 'New message from ali_hassan'                 , '2026-10-02 18:07:00' , 0, 'CHAT'),
    (32, 1 , 'New message from sara_khan'                  , '2026-10-02 18:16:25' , 1, 'CHAT'),
    (33, 3 , 'New message from zain_abbas'                 , '2026-10-05 16:45:40' , 1, 'CHAT'),
    (34, 10, 'New message from ayesha_noor'                , '2026-10-08 09:34:10' , 0, 'CHAT'),
    (35, 8 , 'New message from fatima_zahra'               , '2026-10-12 11:24:25' , 1, 'CHAT'),
    (36, 6 , 'New message from hira_shah'                  , '2026-10-12 11:38:00' , 1, 'CHAT'),
    (37, 7 , 'New message from usman_tariq'                , '2026-10-14 20:05:25' , 0, 'CHAT'),
    (38, 1 , 'New message from maryam_iqbal'               , '2026-11-03 10:02:25' , 0, 'CHAT'),
    (39, 4 , 'New message from sara_khan'                  , '2026-11-08 16:03:40' , 1, 'CHAT'),
    (40, 2 , 'New message from ayesha_noor'                , '2026-11-08 16:24:40' , 1, 'CHAT');

-- Comment_Notif (10)
INSERT INTO Comment_Notif (NotificationID, CommentID) VALUES
    (1, 1),
    (2, 2),
    (3, 3),
    (4, 4),
    (5, 5),
    (6, 6),
    (7, 7),
    (8, 8),
    (9, 9),
    (10, 10);

-- Reaction_Notif (10)
INSERT INTO Reaction_Notif (NotificationID, ReactionID) VALUES
    (11, 11),
    (12, 12),
    (13, 13),
    (14, 14),
    (15, 15),
    (16, 16),
    (17, 17),
    (18, 18),
    (19, 19),
    (20, 20);

-- Follow_Notif (10)
INSERT INTO Follow_Notif (NotificationID, FollowerUserID, FollowedUserID) VALUES
    (21, 1, 4),
    (22, 2, 9),
    (23, 3, 4),
    (24, 5, 2),
    (25, 5, 10),
    (26, 6, 7),
    (27, 7, 6),
    (28, 8, 3),
    (29, 9, 6),
    (30, 10, 5);

-- Chat_Notif (10)
INSERT INTO Chat_Notif (NotificationID, ChatID) VALUES
    (31, 1),
    (32, 2),
    (33, 4),
    (34, 5),
    (35, 7),
    (36, 8),
    (37, 10),
    (38, 11),
    (39, 13),
    (40, 14);

SELECT 'Users' AS TableName      ,COUNT(*) AS TotalRows FROM Users
UNION ALL SELECT 'Profile'       ,COUNT(*) FROM Profile
UNION ALL SELECT 'Content'       ,COUNT(*) FROM Content
UNION ALL SELECT 'Post'          ,COUNT(*) FROM Post
UNION ALL SELECT 'Story'         ,COUNT(*) FROM Story
UNION ALL SELECT 'Interaction'   ,COUNT(*) FROM Interaction
UNION ALL SELECT 'Comment'       ,COUNT(*) FROM Comment
UNION ALL SELECT 'Reaction'      ,COUNT(*) FROM Reaction
UNION ALL SELECT 'Follower'      ,COUNT(*) FROM Follower
UNION ALL SELECT 'Chat'          ,COUNT(*) FROM Chat
UNION ALL SELECT 'Notification'  ,COUNT(*) FROM Notification
UNION ALL SELECT 'Comment_Notif' ,COUNT(*) FROM Comment_Notif
UNION ALL SELECT 'Reaction_Notif',COUNT(*) FROM Reaction_Notif
UNION ALL SELECT 'Follow_Notif'  ,COUNT(*) FROM Follow_Notif
UNION ALL SELECT 'Chat_Notif'    ,COUNT(*) FROM Chat_Notif;
GO

--QUERIES  (Q1-Q4 are in the report with Relational Algebra)

-- Q1: Public posts with the author's profile name (Users - Profile - Content - Post)
SELECT  u.Username,
        pr.DisplayName,
        c.Caption,
        po.Visibility,
        c.CreatedAt
FROM    Users   u
JOIN    Profile pr ON pr.UserID    = u.UserID
JOIN    Content c  ON c.UserID     = u.UserID
JOIN    Post    po ON po.ContentID = c.ContentID
WHERE   po.Visibility = 'Public'
ORDER BY c.CreatedAt DESC;
GO

-- Q2: Top-level comments since 10 Oct 2026 with commenter and post owner (Users joined twice)
SELECT  cm.InteractionID AS CommentID,
        cu.Username      AS Commenter,
        ou.Username      AS PostOwner,
        po.ContentID     AS PostID,
        cm.CommentText
FROM    Comment     cm
JOIN    Interaction i  ON i.InteractionID = cm.InteractionID
JOIN    Users       cu ON cu.UserID       = i.UserID
JOIN    Post        po ON po.ContentID    = i.PostID
JOIN    Content     c  ON c.ContentID     = po.ContentID
JOIN    Users       ou ON ou.UserID       = c.UserID
WHERE   cm.ParentCommentID IS NULL
  AND   i.CreatedAt >= '2026-10-10'
ORDER BY i.CreatedAt;
GO

-- Q3: Unread follow notifications with recipient and follower (specialization + 'triggers')
SELECT  n.NotificationID,
        rcp.Username AS Recipient,
        flw.Username AS Follower,
        n.NotificationText,
        n.CreatedAt
FROM    Notification n
JOIN    Follow_Notif fn  ON fn.NotificationID = n.NotificationID
JOIN    Users        rcp ON rcp.UserID        = n.RecipientID
JOIN    Users        flw ON flw.UserID        = fn.FollowerUserID
WHERE   n.IsRead = 0
ORDER BY n.CreatedAt;
GO

-- Q4: Users having 3 or more followers (JOIN + GROUP BY + HAVING)
SELECT  u.UserID,
        u.Username,
        COUNT(f.FollowerUserID) AS TotalFollowers
FROM    Users    u
JOIN    Follower f ON f.FollowedUserID = u.UserID
GROUP BY u.UserID, u.Username
HAVING  COUNT(f.FollowerUserID) >= 3
ORDER BY TotalFollowers DESC, u.Username;
GO

-- Q5: BONUS - Reaction count by type on Public posts (JOIN + GROUP BY)
SELECT  r.ReactionType,
        COUNT(*) AS TotalReactions
FROM    Reaction    r
JOIN    Interaction i  ON i.InteractionID = r.InteractionID
JOIN    Post        po ON po.ContentID    = i.PostID
WHERE   po.Visibility = 'Public'
GROUP BY r.ReactionType
ORDER BY TotalReactions DESC, r.ReactionType;
GO

-- Q6: BONUS - Chat messages since 1 Nov 2026 with sender and receiver names
SELECT  ch.ChatID,
        s.Username AS Sender,
        r.Username AS Receiver,
        ch.MessageText,
        ch.SentAt
FROM    Chat  ch
JOIN    Users s ON s.UserID = ch.SenderID
JOIN    Users r ON r.UserID = ch.ReceiverID
WHERE   ch.SentAt >= '2026-11-01'
ORDER BY ch.SentAt;
GO
