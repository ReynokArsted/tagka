#ifndef TagList_H
#define TagList_H

#include <QAbstractListModel>
#include <QColor>
#include <QList>
#include <QStringList>
#include <QVariantList>

#include "Tag.h"

class Storage;

class TagList : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(QStringList names READ names NOTIFY namesChanged)
public:
    enum TagRoles
    {
        NameRole = Qt::UserRole + 1,
        ColorRole,
        ModelIndexRole,
        IdRole,
    };

    explicit TagList(Storage *db, QObject *parent = nullptr);

    QHash<int, QByteArray> roleNames() const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QStringList names() const;

    Q_INVOKABLE void move(int from, int to);
    Q_INVOKABLE void addTag(const QString &name);
    Q_INVOKABLE bool removeTag(int tagId);
    Q_INVOKABLE bool assignTagsToFile(const QList<QString> &paths, const QVariantList &tagIds);
    Q_INVOKABLE bool removeAllTags(const QList<QString> &paths);
    Q_INVOKABLE QColor colorForId(int tagId) const;
    Q_INVOKABLE bool setThingColor(int tagId, const QColor &color);

signals:
    void namesChanged();
    void newFileAdded(const QString &path);
    void tagsAssigned(const QStringList &paths);
    void tagColorChanged(int tagId);

private:
    void reload();

    QList<Tag*> _Tags;
    Storage *_db = nullptr;
};

#endif
